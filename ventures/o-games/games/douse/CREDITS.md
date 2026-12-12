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
These come from "SFX Kit" by Wyzowl, distributed in the npm package @fastmotion/sfx 0.6.0 under CC0 1.0 (`assets/sfx/LICENSE-CC0.txt`). Studio O trimmed them and converted them to mono MP3. The files keep their source loudness (measured integrated loudness below, ffmpeg ebur128); the in-game mix sets each one's level in `src/audio.js`.

| Game file | Source file | Used for | LUFS |
| --- | --- | --- | --- |
| assets/sfx/splash.mp3 | sounds/everyday-props/props-splash.flac | water hitting walls and floors | -23.4 |
| assets/sfx/hose.mp3 | built by Studio O from props-splash.flac: 1,400 short pitch-varied grains layered into a seamless 3 s loop | the hose bed | -15.3 |
| assets/sfx/drip.mp3 | sounds/everyday-props/props-drip.flac | drips under the steam when a flame is doused | -19.4 |
| assets/sfx/boom.mp3 | sounds/booms-and-bass/boom-hit-strong.flac | backdraft | -34.2 |
| assets/sfx/thump.mp3 | sounds/booms-and-bass/boom-hit-medium.flac | floor burn-through | -36.9 |
| assets/sfx/slam.mp3 | sounds/cinematic-hits/cinematic-slam-big.flac | gas canister blast | -31.4 |
| assets/sfx/whoosh.mp3 | sounds/whooshes/whoosh-medium-hard.flac | backdraft rush | -25.1 |
| assets/sfx/drum.mp3 | sounds/cinematic-hits/cinematic-drum-big.flac | call-out start | -30.8 |
| assets/sfx/coins.mp3 | sounds/money/money-coins-pour.flac | call-out won | -31.4 |
| assets/sfx/register.mp3 | sounds/money/money-register.flac | garage purchase | -30.0 |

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
- rain-loop: placeholder hose bed for the moment before the recorded loop has decoded
- fire-crackle: the fire bed

## Music
The music is procedural, generated with WebAudio by Studio O (`src/audio.js`). No recordings are used.

## Known audio gaps
The hose bed is now built from the recorded splash. The cat meows (plinkfx cat-meow) are still synthesised. This sandbox can only reach npm, and npm has no recorded CC0 meow. Recorded meows, from a CC0 or licensed library, are queued for the next audio pass. A human listening check at default volume has not been logged yet.

## In-game loudness (measured 2026-12-12)
The in-game mix is measured, not estimated: `tools/loudness.cjs` captures each sound, both beds and all four music cues from the WebAudio output in headless Chromium, and `tools/lufs.py` applies ITU-R BS.1770 K-weighting. Every event's momentary max (400 ms) sits within ±3 LU of the sound-effect median (about -28 LUFS), in two independent runs. Report: `tools/evidence/gate5/loudness.txt`.
