# Platform: live settings, measurement, input checks, load tests

## Change something in the running game
Roblox's own config service holds the live settings (Creator Hub, the experience, **Configs**). Two configs of type JSON:

| Key | Example | Effect |
|---|---|---|
| `modes` | `{"brawl": false}` | `pc duel 2v2 3v3 brawl story guardian shop`, plus `removal` and `removalMoving` (below). What is not listed keeps its released state |
| `numbers` | `{"Pay.win": 180, "Skills.Quake.damage": 16}` | A path into Pay, Prices, Modes, FightRules, Skills, Scaling or GuardianHealth (`GuardianHealth.EmberFox.Legend.3`: Guardian, level, players) |

- Publishing reaches every running server within about a minute. Modes and prices change at once; fight numbers wait until nobody on that server is fighting. Players' devices get the same numbers.
- Removing an entry restores the released number. The Configs page keeps the history and can restore an earlier version.
- A number may go from a quarter of the released one to four times it. Whole numbers stay whole, shares stay at or below 1, attack warnings never get shorter, and team sizes, arena sizes and set counts need a release. A refused entry is skipped with a warning; the others still apply.
- The fight numbers were tuned as one set. Run the simulation (`sim/`) before changing one.

## Staging copy
A second experience with its own Configs page, so nothing tried there touches the live game. It needs its own line in `content/Places` (integration). In Studio, Configs > **Publish As** copies its settings to the live one, replacing everything there. The experience itself does not exist yet.

## What is measured
`server/common/Measure.luau` lists every event and its fields. The platform records by itself: the first-visit funnel, all Essence earned and spent (read from the save), frame time per device, server step time and dropped input. Roblox's dashboards already have return after 1 and 7 days, session length and Robux sales.

Other streams call:
- `Analytics.match(player, save, result)` once per player where the match is paid (`Data.finish`). It gives match length and results, and pick and win rate per skill.
- `Analytics.log(player, "chapter_start", { chapter = "Fire1" })` and the like, for story, Guardian Fights, shop views and queue waits.

Milestones and Essence are read from the save. Calls that report them again are accepted and ignored.

## Checks on what devices send
A fight host uses the returned position in the rules:

```lua
Guard.placed(player, x, z)              -- start of a fight, and every respawn
Guard.push(player, e.x, e.y, e.z)       -- for every "impulse" event on a player
f.x, f.z = Guard.moved(player, x, z, f.grounded, 22 * fight:speed(f), dt) -- each frame, before the rules step
```

- Wrong or too frequent messages are dropped and counted. Players who keep sending them are removed (`removal`).
- Impossible movement is followed no faster than the fighter could have run, so it gains at most a quarter. Removing players for it (`removalMoving`) is **off** until honest scores have been read in real Roblox matches: `Guard.points(player)`, second value, should stay under about 50.
- Not caught: a device that ignores being knocked back, and programs that play well with allowed input.

## The tests
| File | Shows |
|---|---|
| `run.luau` | Settings, requests, input checks and events, on the real server files |
| `run-movement.luau` | Honest bots on good, phone and bad connections are never removed; cheating bots gain little and mostly are |
| `run-load.luau [seconds]` | Every battle mode at full size with real messages: script time per step, message sizes, calls to Roblox, against Roblox's limits. Before a release run it alone with `60`: only then is the 8 ms step judged strictly |
| `run-load-story.luau [all] [text]` | The same for chapters with 2 players and Guardian Fights with 4. `all` plays every step of every chapter in the book and every Guardian on Legend, judged at 8 ms; run it again when a temple's chapters arrive |
| `fake.luau` | The stand-in for a Roblox server they run on |

**Tested in the cloud:** script time, message sizes (estimated from the values sent), calls to saves and analytics per player.
**Worked out only:** 100,000 and 1,000,000 players. Roblox's limits grow with players online, so the share used stays the same.
**Not tested yet:** Roblox's physics, frame rate on phones, real network traffic. In Studio or a live server, read `ServerMs` and `ServerMsSlow` on Workspace.
