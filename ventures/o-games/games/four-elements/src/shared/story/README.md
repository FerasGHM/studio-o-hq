# Story rules (stream 9)

Pure rules, no Roblox, used by the server, the client and the tests. Everything here is run from a hook that `Session` calls at each fixed step.

| File | What it does |
|---|---|
| `Shapes` | Ground shapes of boss attacks. The same numbers draw the warning and decide who is hit |
| `Pattern` | Phases, attacks, warnings, openings and what stays on the ground. For mid-bosses, temple Guardians and Guardian Fights |
| `Compat` | Temporary. What bosses need from `rules/Fight` until stream 1 has it. Call `Compat.on(fight)` once per fight; it switches itself off |

## A boss
A boss is an ordinary fighter in the fight, on the enemy team, with a `Def` table:

```lua
local Pattern = require(Shared.story.Pattern)
local b = Pattern.new(fight, fighter, def, { rng = rng, players = 2, speed = 1, phase = 1, reach = 52 })
-- after every fight:step(dt):
for _, m in b:step(dt) do --[[ m.kind, m.info: send to the players ]] end
```

- `players` switches on attacks with `minPlayers`. `speed = 1.25` shows every attack for less time (Champion), never under 0.35 s. `phase` restarts at the phase reached. Set `fighter.maxHp` before `Pattern.new` to scale health; otherwise `def.health` is used.
- `size` is how far the body reaches from its centre. Player moves hit anywhere on it.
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
`telegraph` { id, shape, x, z, fx, fz, delay, active, element, jump, guard, follow, lock, pair } · `land` { id } · `unmark` { id } · `boss` { mode = rest, show, open, shift, dead; attack, phase, time } · `zone` { id, x, z, radius, time, element, slow } · `sweep` (all zones gone).

## Testing without Studio
`tests/story/host.luau` runs a fight with any number of fighters, bosses and simple physics. `tests/story/pupil.luau` is a bot player who sees the warnings, sometimes fails to react, and learns each attack; its chances are the simulation's (level 3 beginner, 4.5 average, 6 good). Pass the same `memory` table to each attempt. `tests/story/run_pattern.luau` shows how to measure the number of attempts a boss takes.
