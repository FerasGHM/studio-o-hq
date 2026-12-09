# Echo: design (2026-12-09)

Picked from idea run 1 (scores 4/4/4/5/5/3, "pass"). Feras asked for it as a full production web game alongside Douse. The bar is `ventures/o-games/quality/game.md`.

## Market check
- **Dark Echo** (RAC7, 2015, Steam/iOS; Game Rant 4.5/5): the reference for "sound made visible". Top-down horror on foot, slow, premium. Proves the look is striking and memorable.
- **Space Waves** (CrazyGames, 248M plays, 8.7): the portal proof that a one-input, auto-scrolling, instant-retry "% reached" flyer is a mass-market format.
- **Echolocation on the web today:** only jam games on itch.io (Echobat, Echo Cave, The Bat's Echo, Sonar). None is polished, none is on CrazyGames or Poki. There is a clear gap.
- **Originality:** Echo is not a horror walker (Dark Echo) and not a wave-dodger (Space Waves). It is a side-scrolling flyer where you cannot see: each ping lights the cave for a moment, then you fly from memory. Pings are a budget, so knowing *when* to look is the skill.

## Core loop (one cave, about 20-40 s)
1. The bat hangs at the cave mouth. The first input starts the flight and fires a free ping.
2. **Controls:** move the mouse (or drag anywhere on touch, relative) to steer; click/tap or Space to ping. Arrows/W-S steer on keyboard.
3. **Sonar:** a ring expands from the bat. Wherever it touches rock, the rock lights up with a bright contact flash and fades over 1.5-2.6 s (shorter in later worlds). Echo blips come back in stereo, timed to the distance of what the ring hit.
4. **Ping budget:** 3 charges, slow refill. Moths (the only warm light in the dark) refill one each.
5. **Death:** touching rock. Hit-stop, crash sound, and the whole screen lights up red for a moment so you see what you hit. Retry is one tap, under 0.5 s. A % reached is saved per cave.
6. **Stars:** reach the exit; catch all 3 luna moths; finish within the ping par.

## Worlds (10 caves each, plus a daily cave)
| World | Look | New idea |
| --- | --- | --- |
| 1 Whisper Hollow | Violet sonar, indigo rock | Walls, stalactite teeth, squeezes, forks with a blocked branch (ping to choose) |
| 2 Drip Grotto | Aqua sonar, wet slate | Cracked stalactites fall when a ping hits them (ping early, not late); drips light small ripples |
| 3 Crystal Deep | Pink sonar, amethyst | Crystals ring when hit and send their own ring onward: chain them to see far |
| 4 Silk Halls | Pale-green sonar, moss grey | Spiders that rise and fall on threads; they are only visible while lit |

## Progression
- Level map per world with best % and stars; next cave unlocks on a clear, next world on clearing cave 10.
- 6 bat skins unlocked by total stars (each skin tints the sonar).
- Daily cave from the date seed, mixing all hazards.
- Saved via CrazyGames data module, localStorage elsewhere.

## Art direction: "sound made visible"
- The screen is almost black. Colour only exists where sound has touched it, plus warm moths and the moonlit exit. That contrast is the thumbnail.
- Rock is painted per cave into cached chunks: deep strata, speckle and a bright rim on the passage edge. The sonar reveal fades it column by column; a white-hot contact line marks the moment a ring touches.
- Drifting dust that glints as each ring passes, the warm moth glows and the entrance and exit light stop the dark from feeling empty. (A parallax far layer was cut for frame time.)
- Pip the bat: big ears, wing membranes with finger bones, blinking eyes, an open-mouth "ping" pose, and a tumble on death.
- Portrait play rotates the cave so the bat flies upward; the cave keeps its full width.

## Audio
- Sonar ping: synthesised chirp into a generated cave reverb. Echo returns: short blips scheduled from what the ring actually touches, panned and filtered by distance.
- Recorded CC0 (Wyzowl SFX Kit via @fastmotion/sfx): drips, impacts, whooshes, shimmer. Synthesised: wings, crystal chimes, spider skitter, UI.
- Procedural ambient music per world (pads, sub drone, sparse plucks), ducked under pings.

## Difficulty
- Hand-set ramp per world (speed, memory fade, ping refill, gap widths), checked by bots in `tools/`: `feasible.mjs` (every cave solvable by an all-seeing bot), `bot.mjs` (idle must die everywhere; skill curves), `brain.mjs` (bot that only knows what it has seen, with an optional human model: reaction delay, aim noise, short planning).
- The first fork (1-4) has both branches open; blocked branches start at 1-7, and a ping from before the fork always reaches the blocking rock.
- Falling stalactites fall when a ring touches them; they fall slowly enough (0.35 s shake, then g 900) that you can pass above or below them.
- Ping par per cave = median pings of a skilled bot (`tools/par.mjs`).

## Monetisation (CrazyGames SDK v3)
- Midgame ad only on returning to the map, and at most every 3 minutes.
- Optional rewarded "keep flying" revive after a death past 30%, once per attempt.
