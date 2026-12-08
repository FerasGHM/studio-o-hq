# Portal scan: what is winning on CrazyGames and Poki (7 Dec 2026)

Researcher pass for O Games product 1. Sources fetched 7 Dec 2026. Direct crawling of crazygames.com and poki.com is blocked from our cloud environment, so lists come from page fetches and AppBrain's CrazyGames stats.

## All-time leaders on CrazyGames ([AppBrain](https://gamestats.appbrain.com/portals/crazygames))
Bloxd.io 510M plays, Space Waves 248M, Ragdoll Archers 177M, Racing Limits 123M, Shell Shockers 112M, EvoWars.io 111M, Smash Karts 106M, BuildNow GG 90M, Four Colors 80M, Slice Master 78M.

## Rising on CrazyGames (plays gained per day, same source)
Bid Boss +82K/day (simulation), Fragen +35K, Police vs Thief +20K, Totally Legal Driving +16K, Zero Gravity Battleground +14K, Conquest.io +12K, Field Master +9K.

## New and hot on CrazyGames (7 Dec, [Hot](https://www.crazygames.com/hot), [New](https://www.crazygames.com/new))
Dominant new-release patterns: idle/tycoon with upgrades (Taco Tuesday, Popcorn Palace, Fashion Shop, Kingdom War Idle), "satisfying" chore sims (Mow Money Mow Problems, Power Wash, Leaf Cleanup, Scrub Shift, Dig a Hole, Deep Digger), ragdoll/physics destruction (Ragdoll Realm, Voxplode, City Chaos), obby/3D Roblox-likes, .io multiplayer.

## Poki "Popular this week" ([Poki](https://poki.com/))
Master Chess, Subway Surfers, Chess Pro, MineFun.io, Tag, Rainbow Obby, Drift Boss, Retro Bowl, Stickman Hook, Monkey Mart, Blocky Blast Puzzle, Level Devil. Poki's trending five: Level Devil, Smash Karts, Subway Surfers, Blocky Blast Puzzle, Drive Mad.

## Benchmarks that fit our capability (clean vector/procedural art, code-first)

| Game | Evidence | Why it wins | Fit |
| --- | --- | --- | --- |
| [Space Waves](https://www.crazygames.com/game/space-waves) (do.games, Apr 2024) | 248M plays, 8.7 from 6.1M votes | One-button (hold to rise), instant start, 3 worlds of hand-made levels + endless + race, progress bar on death, skins. Geometric neon art. | High |
| [Slice Master](https://www.crazygames.com/game/slice-master) (PlayCalm) | 78M plays, 8.5 from 1.3M votes | One-button timing, satisfying slicing, coins to unlock 9 knives, score multiplier at level end | High |
| [Mow Money Mow Problems](https://www.crazygames.com/game/mow-money-mow-problems) (GKG, Dec 2026) | New, 7.6 | Hold-and-release launch, satisfying clearing, 4 upgrades, 6 mower evolutions; "every cut stays cut" | Medium (3D-leaning genre) |
| Level Devil (Poki exclusive) | Poki top 5 trending | Troll precision platformer, minimal art, highly clippable | Medium (needs great level design) |
| Stickman Hook (574M plays per Game Developer, Apr 2025) | Poki popular | One-button swing physics, short levels, skins | High |
| Drive Mad (Poki exclusive) | Poki top 5 trending | Physics driving levels, simple art | Medium |

## What the winners share
1. Gameplay in under 5 seconds, one input, rules learnt by playing.
2. Short attempts (5 to 30 s) and instant restart; a progress marker on failure ("74%").
3. A spine of progression: worlds of levels, or upgrades/evolutions, plus cosmetic unlocks.
4. Strong game feel: tight controls, particles, screen shake, sound on every action.
5. One consistent, clean art style; readable at 800x450.

## Requirements that shape the build ([quality](https://docs.crazygames.com/requirements/quality/), [gameplay](https://docs.crazygames.com/requirements/gameplay/), [technical](https://docs.crazygames.com/requirements/technical/))
- Initial download at most 20 MB for the mobile homepage (50 MB hard cap); time to gameplay at most 20 s.
- Land in gameplay immediately or with one click; skippable in-game tutorial; visuals over text.
- Legible at the listed iframe sizes (smallest 800x450); physics consistent at 144/165 Hz.
- No custom fullscreen button; avoid Escape and Ctrl+W; English plus SDK locale.
- Original name and assets; no generic name; PEGI 12; not aimed at kids.
- Safari audio: resume the AudioContext on a user gesture. Disable text selection on body.

## AI-content policy
CrazyGames' public docs state no rule on AI-generated games and no disclosure requirement (checked the requirements pages above; [Playgama's summary](https://playgama.com/blog/business-faqs/what-is-the-crazygames-policy-on-publishing-ai-generated-gam/) agrees). Games are judged by human QA like any other. Rejection reasons that matter to us: clones or asset flips, bugs, content aimed at kids.
