# Story (stream 9): how to build a chapter

Pure rules, no Roblox, used by the server, the client and the tests. `Session` runs them at each fixed step.

| File | What it does |
|---|---|
| `Stage` | Runs a chapter: its steps, enemies, devices, checkpoints. **The types at its top list every field a chapter can have** |
| `Pattern`, `Shapes` | Boss attacks: phases, warnings, openings, what stays on the ground. Also for Guardian Fights |
| `Foes` | The twelve ordinary enemies |
| `Course` | Platforms, doors, crumbling and moving ledges, routes |
| `Ride` | The mine cart and the glider |
| `Palette` | Named surfaces (`look`) for maps, solids and creatures |

## A temple agent's files
You own one temple. Everything else on this page is the framework's: ask thread "Build the story framework" for a change, it answers fast.

| What | Where |
|---|---|
| The nine chapters | `shared/content/Chapters/<Temple>.luau`. If it grows past about 400 lines, put parts beside it in `Chapters/<Temple>Parts.luau` |
| Their text | `shared/content/Strings/Story<Temple>.luau` |
| Their places | `places/story/maps/<Temple>/<Name>.luau`, named by the chapter: `map = "Fire/AshRun"` |
| Bodies and special effects of your bosses | `client/story/bosses/<boss id>.luau` |
| Tests | `lune run tests/story/run_<temple>.luau [Fire3]` plays your chapters with bot players at three levels |

Finished means: the test passes, the nine chapters take the average test player about 60 minutes (see Length), the Guardian falls at attempt 4 to 8, and every map has been looked at in pictures (below). Do not add rewards or mechanics the plan does not name.

**Length.** Feras wants about 90 minutes a temple. The test reports 60 minutes of test-player time as that, a factor of 1.5. Counted: everything the average test player lives through between a chapter's first and last second, failed attempts included. Not counted, and the reason for the factor: it reads no dialogue, never looks around or loses the way, already knows every puzzle's answer, and spends no time on results and loading between chapters. The 1.5 is an estimate made before anybody has played; the first real playtest replaces it (`Read.FACTOR`). Do not stretch a chapter to reach the number.

## A chapter
`Chapters/Around.luau` holds five finished ones; read Ash2 and Finale1 first. The smallest:

```lua
{ id = "Fire1", temple = "Fire", index = 1, kind = "run", name = "story.Fire1.name", map = "Fire/AshRun", sky = "evening",
  start = { { x = 0, z = 14 }, { x = 5, z = 14 } },        -- two players at most
  ground = function(x, z) return "Grass" end,              -- arena floor, cells 1 to 30 (as in rules/Map); leave out for a course of solids
  reward = { essence = 300, items = {} }, goal = {}, lines = {},
  steps = { { objective = "story.Fire1.1", say = { "story.Fire1.a" }, waves = { { { kind = "Hound", count = 3 } } } } } }
```
- **Coordinates**: studs from the middle of the place, `y` = height of the ground (0 = arena floor). An arena is 120 by 120; players stay within 57 of the middle. The first camera looks toward -z.
- **`kind`** is one of fight, run, puzzle, midboss, guardian. Essence: 300; mid-boss 600; Guardian 1,500. `items` holds only a mid-boss's look (`look:Name`). Elements, ultimates and the second set are given by the save code; leave them out.
- **Steps** run in order. One ends when everything it asks for is met: `waves`, `time`, `reach`, `hold`, `all` or `order` of devices, `solved(stage)`, `boss`, `rival`, or the end of a `ride`. Meanwhile it can have `stream` (enemies that keep coming), `hazards` (warned blows by the room, a boss phase without the boss), `flood`, `chase`, `wind`, `lifts`, `allies`, `lost(stage)`.
- **Failing**: three knock-outs in a step group, or one against a boss or rival, and the attempt restarts at the last `checkpoint = true` step, in the boss phase reached. After three losses at one place the `hint` is shown. Give every boss phase and rival a hint.
- **Text**: say the goal in one line (`objective`), at most three spoken lines before a step. `{ who = "ash", key = ... }` for another speaker; plain keys are the mentor.
- **Your own code** in a step: `start(stage)`, `each(stage, dt)`, `done(stage)`, `used(stage, device, fighter)`. Useful: `stage.data` (yours; cleared by nobody, so set it in `start`), `stage.since`, `stage.t`, `stage:living()`, `stage:spawnFoe({ kind = "Wisp" }, { x, z })`, `stage:blast(x, z, radius, { delay, damage, element })`, `stage:set(id, on)`, `stage:on(id)`, `stage:solid(id, there)`, `stage:move(id, x, z)` (a rolling ball), `stage:thing(id, { body, x, y, z, fx, fz })` (a creature that only shows itself, five times a second; nil removes it), `stage:slip(f)` (small damage, back to the last safe spot), `stage:line(key)`, `stage:say(kind, info)` (to the screens), `stage.fight.arena:apply(element, x, z, radius, power)`.

### Devices
Levers, plates, braziers: things a player works by striking (any strike or skill), standing on, or bringing something to. `opens` and `closes` name a solid. A step with devices needs `solve(stage, me)`: what the test player should do next, `{ x, z, act = "strike" | "stand" | "fight" | "hit" | "jump" }`; `jump` goes over the gaps on the way, `hit` strikes in the direction `fx, fz` (a weak spot), `now = true` goes on even with an enemy close by.

```lua
devices = { { id = "a", kind = "lever", x = 10, z = -8, opens = "door" },
  { id = "fire", kind = "brazier", x = 0, z = 0, on = true, gives = "torch" }, { id = "kiln", kind = "brazier", x = 20, z = 0, takes = "torch" } }
```
Looks that exist: lever, wheel, plate, brazier, bell, mirror, post, trough, lantern, scale, chime, crystal, ball. For another one, draw it in the map and give the device `kind = "none"`.

### Platforms and runs
`solids = { { x, y, z, w, d, h?, look?, turn?, id?, off?, move?, crumble? } }`: `x, y, z` is the middle of the TOP face. The server, the client and the test player all use this list, so everything a player must stand on or be stopped by belongs here, not in the map. A level jump carries 13 studs, a jump rises 8.

`water = 0.4` makes a solid a body of water: nobody stands on it, and it takes that share of speed from whoever is in it. `flood` in a step is a rising surface that sends back whoever it covers; with `slow = 0.4` it only slows, and with `wave = { low, high, every }` it goes up and down. `wind(t, x, z, phase)` pushes everyone. A boss phase can have its own `flood` and `wind`. `bend = 0.5` turns every shot by that many radians a second.

A run has a `route` (points from start to end; the test player follows it, `chase` moves along it) and `spots` (safe spots, in order). A course without arena ground needs `bottom`, 5 or more, and all its heights well above that: heights under 0 are not seen by the fight rules.

### Enemies
Everywhere: Brawler, Thrower, Warden, Dancer. Fire: Hound, Wisp. Water: Crab, Eel (comes up only in wet ground or a Pool). Earth: Sentinel (weak from behind), Burrower. Air: Hawk, WindDancer (heal near each other). They get stronger with the number of temples the player has finished, by themselves. No more than two attack at once at first. `name`, `body` and `hp` in an enemy's line replace its kind's. Six alive at a time is plenty for a phone. They do not walk off an edge by themselves; only one thrown up onto a ledge, out of reach of everybody, comes down after two seconds. In a ride, `boarders = { { kind = "Brawler", s = 60, side = 2 } }` jump onto the first player's cart; one blow throws them off. `quarry = "deviceId"` sends an enemy (for example a Wisp) to a device instead of a player.

## The whole thing on screen, without Studio
`lune run tests/story/run_place.luau Ash1` plays a chapter through the real server and screens with a test player at the controls; add your own in `tests/story/whole.luau`. `tests/story/trial.luau` is a made-up chapter with every platform, device, ride and attack shape. Pictures of its moments, as a phone shows them: `lune run tests/story/shots.luau <folder> 812 375 Ash2 5`, then `node tests/story/shots.mjs <folder>` (needs the `three` package; its folder in `THREE`). Read both files' heads.
- `sky` is one of day, evening, dusk, night, storm, cave, deep, high, ash, hush.
- In a ride the screens draw the cart or glider and the obstacles; the track belongs in the map.
- Places with several storeys: give `start`, `at` and spots their `y`, or people land on the highest floor.
- A step with `checkpoint = true` needs `at`, where players stand when they come back to it.

## A boss
In a chapter, a step's `boss = def` is enough: the runner adds it, scales it and restarts it. `def.id` names its body file. Two or more at once: `bosses = { defA, defB }` instead. Each has its own bar and phases, the step ends when all are beaten, `stage.bosses[i]` reaches them, and a new attempt keeps each one's phase and leaves out the beaten ones. `spawns` says where they start.

A boss is an ordinary fighter in the fight, on the enemy team, with a `Def` table:

```lua
local Pattern = require(Shared.story.Pattern)
local b = Pattern.new(fight, fighter, def, { rng = rng, players = 2, speed = 1, phase = 1, reach = 52 })
-- after every fight:step(dt):
for _, m in b:step(dt) do --[[ m.kind, m.info: send to the players ]] end
```

- `players` switches on attacks with `minPlayers`. `speed = 1.25` shows every attack for less time (Champion), never under 0.35 s. `phase` restarts at the phase reached. Set `fighter.maxHp` before `Pattern.new` to scale health; otherwise `def.health` is used.
- `size` is how far the body reaches from its centre. Player moves hit anywhere on it.
- Its arena is around the middle of the place (x = 0, z = 0): it keeps within the chapter's `reach` of it.
- On a platform, `def.floor = 40` is the ground it fights on; the other heights in the table count from there.
- A boss is never stunned or pushed. Damage it takes is multiplied by 0 between phases, by `phase.closed` outside openings, by `attack.open` in openings, and then by `def.take(boss, attacker, move, multiplier)` if there is one. Shields, weak spots and "only on wet ground" go in `take`.
- No burst skips a phase, and changing phase clears everything on the ground.

### An attack
```lua
{ id = "Dive", hit = { kind = "lane", range = 60, width = 5 }, delay = 1, active = 0.5, travel = "lane",
  count = 3, opening = 6, damage = 22, leave = { time = 8, dps = 4 } }
```
| Field | Meaning |
|---|---|
| `hit` | Shape: `circle` radius, inner? · `cone` range, angle · `lane` range, width · `ring` range, width, inner? (runs outward) · `sweep` range, width, turn (an arm turning) · `all` range, safe? |
| `delay`, `active`, `opening` | Shown for, dangerous for, open for. The opening is always the same length |
| `aim` | `"boss"`, `"target"`, `"every"`, `"far"`, `"pair"` (two players who must part), `"centre"`, `"random"` with `marks`, a list of frames, or `function(boss, n) return { { x, z, fx?, fz?, shape? } } end` |
| `follow` | The mark follows its player until this many seconds before landing |
| `count`, `gap` | Repeats. With a gap shorter than the delay they overlap |
| `travel` | `"lane"`: the boss runs the lane. `"mark"`: it comes down (or up) on the mark. It moves to the start while the attack is shown |
| `y` | Height while showing. 20 = in the air, -20 = under the ground; out of reach either way |
| `guard` | `"yes"`, `"perfect"` (a plain guard breaks), `"no"` |
| `jump` | Misses anyone off the ground |
| `leave` | Burning, charged or slow ground: `time`, `dps`, `slow` (0 to 1), `radius` |
| `minPlayers`, `everyone` | Group attack; threatens all players |
| `when(boss)` | Skip the attack while false |
| `on.show(boss, marks)`, `on.land(boss, mark)`, `on.done(boss, hits)` | Your own code. `boss:open(seconds, multiplier)` opens it early, for example when a charge hits a post; `boss:zone(...)`, `boss:say(kind, info)`, `boss.data` for your own values |

Attacks come in the order written (`order = "cycle"`), so they can be learned; `"shuffle"` mixes them.

`Pattern.check(def)` lists what breaks the rules of the plan: warnings under 0.35 s, a phase without a hint or an opening, more than half of the attacks threatening everyone. Call it in your tests.

### Messages
`telegraph` { id, shape, x, z, fx, fz, delay, active, element, jump, guard, follow, lock, pair } · `land` { id } · `unmark` { id } · `boss` { id, mode = rest, show, open, shift, dead; attack, phase, time } · `zone` { id, x, z, radius, time, element, slow } · `sweep` (all zones gone).

## A place
```lua
-- places/story/maps/Fire/AshRun.luau
return function(k, chapter)
	k:court("basalt", 100)                                       -- ground around an arena, and invisible walls
	k:block("stone", x, topY, z, w, h, d, { turn = 30 })          -- look, middle and TOP height, size
	k:pillar("marble", x, baseY, z, across, height); k:gate("cloth", 0, 66, 26, 20); k:fire(x, y, z, 4); k:lamp(x, y, z)
	k:around(12, 70, function(x, z, turn, i) end); k:peak("basalt", x, y, z, 90, 120)
end
```
`maps/common/Kit.luau` lists everything; `maps/common/Plaza.luau` is an example. The chapter's `solids` are built for you with their `look`. Scenery nobody can touch gets `solid = false`. At most 1,500 parts, and 300 to 600 is usually enough. No scripts in maps.

**Look at it** without Studio, shapes and colours only:
```
lune run tests/story/draw.luau Fire1
THREE=<folder with npm three>/node_modules/three node tests/story/look.mjs Fire1 /tmp/a.png            four views
... node tests/story/look.mjs Fire1 /tmp/a.png 0,10,34 0,8,-20                                         camera at, looking at
```
Green capsules are the starts, pink ones the devices.

## A boss's body and effects
`client/story/bosses/<boss id>.luau` returns `{ creature = <body>, on = { <message> = function(info, scene) end }, frame = function(scene, dt) end }`; `on` and `frame` are optional. The body is data: bones, parts, poses, swaying, walking; the format is at the top of `client/story/Creature.luau` and `client/story/Bodies.luau` has seven examples. Warnings, landings, burning ground, the health bar and poses are drawn by the framework from the pattern's messages, so `on` is only for messages you send yourself with `boss:say(kind, info)` or `stage:say(kind, info)`. Give those a name of your own, best with the boss's name in front (`crabTide`): the screens already listen to these words (boss, bossbar, bump, carry, chapter, clock, colour, crumble, device, end, failed, fell, foe, guardian, hint, hurt, land, lesson, line, lives, moved, objective, pose, ring, safe, solid, step, struck, sweep, telegraph, thing, unmark, wave, wrong, zone), and one of these with other fields stops the screen.
Poses are named after the attack's `pose` or `id`; otherwise after the mode: rest, show, open, shift, dead. A pose with the phase behind its name comes first: `rest3`, `open2`. The body is drawn at the height of its fighter. The body of an ordinary enemy or of a `stage:thing` is looked for here too, by its `body` name.

See all poses in a row (last number: studs between them):
```
lune run tests/story/draw.luau body src/client/story/bosses/Firebird && THREE=... node tests/story/look.mjs body /tmp/b.png 0,20,70 0,8,0
```
`scene`: `creature`, `at()` (the boss's position), `origin`, `prop(look, x, y, z, w, h, d, opts)` (a part only this client sees), `ring(x, z, radius, element)`, `burst(x, y, z, element, size)`, `shake(strength)`, `sound(name, x, z)`, `later(seconds, fn)`, `t` (the chapter's clock), `data`. Coordinates are the chapter's.

## Testing without Studio
`tests/story/host.luau` runs a chapter or a single boss with simple physics; `tests/story/pupil.luau` is a bot player who sees the warnings, sometimes fails to react, and learns each attack. Its chances are the simulation's: level 3 a beginner, 4.5 average, 6 good. `run_<temple>.luau` uses them for you. For one boss alone, as in `run_pattern.luau`: `Host.new`, `h:add`, `h:boss(def)`.
