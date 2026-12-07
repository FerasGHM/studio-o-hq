# Audit: O Games product 1, which concept to build (7 Dec 2026)

Independent Auditor, clean context. Inputs: `ventures/o-games/quality/game.md`, `research/2026-12-07-portal-scan.md`, `plan.md` (Gate), and the three prototypes. I did not read how they were made.

Method: played each in headless Chromium (Playwright, 907x510, DPR 1) with real key and mouse input. A: a timing bot plus random taps for 60 s. B: 7 full runs, holding Space and releasing in the gold zone, then buying upgrades by mouse in the shop. C: walked and jumped through all 3 rooms, trying 6 jump points on room 2. Screenshots are in `/tmp/audit/`. No prototype logged a console error or page error.

## Scores (1 to 5, higher is better; for risk, 5 means lowest risk)

| Criterion | A: Orbit slingshot | B: Charge-and-smash + upgrades | C: Troll platformer |
| --- | --- | --- | --- |
| Hook, first 10 s | 4: you are moving at frame 1, one tap flings you, and the catch "clunk" is satisfying. The goal planet starts off-screen, though. | 4: the hold meter, a "PERFECT!" pop and glass shattering all land inside 5 s. | 3: room 1 is an empty walk to a door. The payoff (the floor drops) comes only in room 2. |
| Clarity with no text | 4: the dashed rings read as "catch zones" and the green planet reads as the goal. The tangent release is learnt in 1 to 2 tries. | 3: the meter is clear. The shop needs words ("Mass / heavier ball") and numbers on the walls. | 4: a door is a door and spikes are spikes. The trolls are unclear by design. |
| Originality vs benchmarks | 3: not a clone of any benchmark. Orbit-hopping exists as a hyper-casual subgenre, and the neon-dots-on-navy look sits close to Space Waves. | 3: hold-release launch plus an upgrade shop is a crowded genre (Learn to Fly, Mow Money's hold-and-release). It is a clone of no single game. | 1: beige background, black tile blocks, a lone square hero, and floor tiles that drop you into spikes. That is Level Devil's signature trap and look. QA would likely call it a clone. |
| Depth for 10+ min and D1 return | 4: release timing x orbit speed and direction x moving hazards x planet spacing supports 40+ authored levels in 3 worlds, best %, and skins. Proven by Space Waves and Stickman Hook. | 3: the upgrade loop is good for session time (my 7 runs went 76 m to 250 m). Skill is one timing press per run, then you watch. The world is endless random walls with no end goal, so the reason to return tomorrow is weak. | 3: depth is only as good as each hand-made gag. Every level needs a new joke. |
| Thumbnail / clip appeal (CTR) | 3: a comet trail swinging between planets is pretty but quiet. It needs a character and colour to pop. | 4: a big ball smashing crystal walls with shards flying is the most clickable still. | 4: troll deaths are the most viral clip format (Level Devil). |
| Feasibility, ~9 days, code-drawn art, synthesized audio, one builder | 4: the core loop already feels right. Levels are a few planets and hazards each, so they are cheap to author and bot-verify. Vector art fits naturally. | 3: balancing the economy plus enough "upgrade depth" to equal 40 levels is fuzzy, and destruction physics must look premium. | 2: 40 good troll levels is a level-design craft problem. Gags are slow to invent and test, and the art can't drift far from Level Devil without rethinking the concept. |
| Risk | 3: main risk is "too easy / too samey" (see below) and looking like Space Waves. | 3: shallow skill means D1 risk, and it is a crowded genre. | 1: clone rejection at QA. The troll genre also breaks our own Fairness bar ("every death clearly the player's fault"). |
| **Total /35** | **25** | **23** | **18** |

## Blind side-by-side (once finished, would a player pick it out as the weaker game?)
- **A vs Space Waves / Slice Master:** it can stand as a peer if it gets a character, music and 40 tuned levels. The one-tap skill loop is the same class as Space Waves and Stickman Hook, the two biggest one-button games in the scan. Without a distinct art identity it reads as "Space Waves' cousin" and loses the side-by-side.
- **B vs Slice Master:** it is close to a peer on feel and juice. It loses on skill: Slice Master asks for a timing decision every second, while B asks for one per run and then you watch. A player would rate it fine but forgettable.
- **C vs Level Devil:** it would be picked out as the weaker copy straight away. Level Devil owns the look, the gag and the audience, so we would be competing on its home turf.

## Pick: A (Orbit slingshot)
It has the best fit with the quality bar's Content row (40 levels / 3 worlds), the Fairness row (deterministic and skill-based), the Learnability row, and our build capability. It also has the clearest route to the Gate's playtime and conversion metrics.

## What A MUST have to clear the bar
1. **A readable aim at every moment.** At level start the camera frames the current planet and the next catch ring (today the goal and next planet start off-screen: `a0b.png`). Show a short faint tangent "ghost line" in world 1 only, then remove it. The Fairness bar fails if players die to targets they couldn't see.
2. **A real difficulty curve, bot-verified.** Today any orbit-disk entry counts as a catch, and my simple timing bot cleared all 4 levels repeatedly in 60 s with **0 deaths**. Needed:
   - Shrink the catch to the ring band, or make planets you graze cause a death.
   - Add mechanics per world: World 1 static plus orbit speed and direction changes; World 2 moving hazards and moving planets; World 3 reversing orbits, one-shot "crumbling" orbits, boost rings.
   - Ship ≥40 levels.
   - Gate every level in CI with the Playwright bot: it must be solvable, and the median human-like attempts must rise across each world.
3. **An identity that is NOT Space Waves.** Make the comet a named character with a face and skins. Give each world its own warm or cold palette with code-drawn planets (rings, craters, moons). Use a custom font (not system-ui, which is used today) and an original name. Check this against "Originality: distinguishable at a glance".
4. **Progression and a reason to return.** A level map with best % and 3-star stardust pickups per level (replay value). Stardust unlocks cosmetic skins and trails. Save locally and through the SDK data module. Add an endless "orbit chain" mode after world 1 for daily-best D1 hooks.
5. **Feel to the bar.**
   - Restart under 0.5 s (today death to retry is 0.9 s and clear to next is 1.4 s).
   - A rising-pitch catch combo plus a synthesized music loop.
   - A brief slow-mo on near-misses.
   - Death shows "%" (already present, keep it).
   - Add a mute toggle, CrazyGames SDK gameplayStart/Stop, and midgame ads only between levels.

## Bugs found (prototype level, so they inform the build rather than block it)
- **A:**
  - The goal is off-screen at start.
  - Levels loop silently after 4 (`li % LV.length`), with no end state.
  - Progress % is straight-line distance to the goal, so it can mislead on winding levels.
  - A catch flips and permanently mutates the planet's spin until reload.
  - There is unused dead code in `tap()`.
  - It uses the default system-ui font.
  - Restart takes longer than 0.5 s.
- **B:**
  - Space in the shop skips the shop, so keyboard-only players can never buy upgrades.
  - The shop says "tap to burn" but boost is hold.
  - The world is `Math.random` each run, so it is not repeatable or tunable.
  - The shop layout is a fixed 660 px wide.
  - There is a dead background loop.
- **C:**
  - The falling-floor trigger (70 px) fires before most players can react. Jumps from x < 260 fail and land you on a 1-tile ledge inside the pit, which is recoverable.
  - The 'H' hidden-spike tile is declared but not implemented.
  - The door is drawn 16 px above its tile.
  - Rooms loop after 3.

## Risks for A
- **Too easy, then boring:** the current tuning is forgiving (0 bot deaths). Without must-have 2 the playtime metric (≥10 min) fails because players finish or get bored fast.
- **"Space Waves-like" perception at QA and on the thumbnail.** It is the same space theme as the #2 all-time game. Mitigate with must-have 3 and a thumbnail showing the character mid-sling with a big colourful planet.
- **CTR is A's weakest metric (3/5).** Plan to make 2 to 3 thumbnail variants and a 15 s clip of a near-miss chain.
- **Level authoring time:** 40 levels in about 9 days with one builder is tight. Use a JSON level format plus the solver bot, and author with templates rather than placing each level freehand.

## Dissent on the other two
- **B is a close second (23 vs 25) and is the better bet on CTR and current trend.** The upgrade and satisfying-destruction pattern dominates CrazyGames' new releases (Mow Money, chore sims, physics destruction). If the studio lead's priority is the CTR and playtime metrics over D1, B is defensible. It would need:
  - hand-placed stages with a finish line;
  - a mid-run skill input (e.g. timed boost or bounce pads);
  - upgrades with visible evolutions of the ball;
  - keyboard shop support.
  My reasons against it: one skill input per run, and an endless random world that gives no "next world tomorrow" pull.
- **C should not be built.** Its look and its core gag match Level Devil, the Poki top-5 game we list as a benchmark. QA's main rejection reason for us is "clones", and the troll premise contradicts our own Fairness bar. The concept would need a different premise, not more polish.
