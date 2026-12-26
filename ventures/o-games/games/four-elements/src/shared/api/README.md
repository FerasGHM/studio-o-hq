# The contracts between streams

Read this before starting a stream. The rules of work are in `plan/build.md`; this page says what the code gives you today. **Where the two differ, for example on who owns a folder, this page wins.** Only the integration owner (thread "Build the game's foundation") edits `src/shared/api`, `places/*/**.project.json` and the automatic checks. Need a change there? Ask that thread.

## Build branch and tests
- Build branch: `claude/project-thread-bdtuva`. Cut your branch from it, push your own branch, and tell the integration owner when it passes. Nobody else merges.
- `tests/all.sh` builds the three places and runs every `tests/<stream>/run*.luau`. `tests/all.sh economy` runs one stream. `selene src` finds misspelled names. Tools: `cargo install lune rojo`, and `cargo install selene --no-default-features --features roblox` (without that feature it checks nothing and reports 0 errors).
- `tests/foundation` fails when a require leads nowhere, when shared code uses Roblox, or when a remote, request or event is used without being listed here.

## Who owns what
| Stream | Folders |
|---|---|
| 1 Fight rules | `shared/rules`, `shared/content/Skills`, `FightRules`, `Strings/Fight`, `tests/rules` |
| 2 Economy and save | `shared/economy`, `shared/content/Pay`, `Prices`, `Quests`, `Strings/Economy`, `server/common/Data`, `Saves`, `tests/economy` |
| 3 Platform | `server/common/Config`, `Analytics`, `Guard`, `Actions`, `client/common/Platform`, `shared/content/Flags`, `Strings/Platform`, `tests/platform` |
| 4 Match | `server/match`, **`server/fight`** (the fight host, also used by Story), **`shared/body`**, `client/match`, `client/common` except `Platform`, `shared/content/Modes`, `Arenas`, `Strings/Match`, `places/match/maps`, `tests/match` |
| 5 Matchmaking | `server/lobby/queue`, **`server/common/Travel`**, `Strings/Queue`, `tests/queue` |
| 6 Lobby | `server/lobby` except `queue`, `shared/lobby` (layout), `client/lobby`, `places/lobby/maps`, `Strings/Lobby`, `tests/lobby` |
| 7 Shop and looks | `server/common/Receipts`, `Wardrobe`, `shared/content/Market`, `shared/content/Shop`, `Looks`, `Strings/Shop`, `client/looks`, `tests/shop` |
| 8 Animation and feel | `client/fx` (with `Show`, `Camera` and `Quality`), `media` |
| 9 Story | `server/story` except `guardians`, `shared/story` (pure rules of chapters and the Guardian pattern system, also used by stream 10), `Strings/StoryFire` to `StoryAir`, `client/story`, `shared/content/Chapters/Around`, `Strings/Story`, `places/story/maps/common`, `tests/story`. Temple agents: `Chapters/<temple>`, `places/story/maps/<temple>` |
| 10 Guardian Fights | `server/story/guardians`, `shared/content/Guardians`, `Strings/Guardians`, `places/story/maps/guardians`, `tests/guardians` |
| Integration | `shared/api`, `shared/content/Places`, `server/common/Boot`, `server/vendor`, project files, `tests/foundation`, `tests/lib`, `tests/all.sh` |

Bold = differs from the first split, because two places need it.

## What you can rely on
**Player data (`Types.Profile`, schema 3).** On the server: `Data.get(p)` to read, `Data.change(p, function(d) ... end)` to change. That is the only way: `fn` must not yield, the client is told by itself, and when `fn` fails or leaves something Roblox cannot store, the whole change is undone and the error is raised. Earned something: `Data.saveSoon(p)`. Must not be lost: `Data.save(p)`; receipts read `Data.confirmed(p)`. On the client: `Save.data()`, `Save.call(name, ...)`, Bus `"profile"`. Screens that show save data redraw on `"profile"`. Old saves from the private test game are converted when they load.

**Ending something, once per player.** `Data.finish(p, result)` for every battle, `Data.chapter(p, chapter, effort)` for a story chapter, `Data.guardian(p, id, level, effort, look)` for a Guardian Fight. Each pays, counts, moves the daily quests, unlocks and saves, and returns `Types.Paid`. The match also calls `Travel/Standing.ended` inside `Data.change` for the hidden skill number and early leaves. `economy/Temples` says which chapters are open.

**Items.** One id format for prices, purchases and rewards: `element:Water`, `skill:Quake`, `ult:Firebird`, `slot:2`, `look:Embers`, `pass:vip`, `essence:500`, `boost:3600`. `Economy.price`, `Economy.buy`, `Economy.give`, and `Economy.award` for story rewards (it pays back what was already bought).

**Fights.** `Session` (server/fight) hosts any number of fighters in any teams: `Session.new(origin, onEnd)`, `:add({ player or brain, model, name }, team, kit)`, `:start()`, `:step(dt)`. A kit is `{ sets = { Set } }`; a player's comes from `Profile.kit(save)`. `FightClient` (client/common) runs the player's side in any place. Rounds, results and modes are built on top by their owners.

**Messages.** `Remotes.luau` lists every remote and every request with its argument checks and rate. Listen with `Guard.on(name, fn)`; answer requests with `Actions.on(name, fn)`. `Events.luau` lists fight events, fighter stats, screen events and analytics names.

**Checks on what devices send.** A place that moves fighters calls `Guard.placed`, `Guard.push` and `Guard.moved` (how: `tests/platform/README.md`). Nothing calls them yet; stream 4 adds it in Session.

**Moving between places.** `Travel.send(players, "match" | "story", ticket)`, `Travel.ticket()` on arrival, `Travel.home(players)`. A Brawl server that takes new players calls `Travel.open(ticket)` and `Travel.shut()`. Seats in a ticket name players by user id; their kit is read from their own save. Teleports need the published places: they cannot be checked in Studio or headlessly.

**A place's server** starts with `Boot.start({ inFight, joined, leaving })` after registering its own actions.

**The lobby and the story.** The Lobby place contains `server/story/gate` and `server/story/guardians/gate` at the same path as the Story place, and starts both with `Gate.start(Queue.party)`. They answer `chapter`, `guardian` and `times` there, check that it is open for everyone in the party, and call `Travel.send`. They may only require `common`, `shared` and their own folder.

**Live numbers.** Changed numbers are written into the content tables (Pay, Prices, Modes, FightRules, Skills, Scaling). Read the table at the moment you use the number; do not copy it into a local at load. If you must build something from it, rebuild it in `Flags.onChange(fn)`.

**Words.** Text shown to players goes in `content/Strings/<Stream>.luau` and is read with `Text.get("stream.key", args)`.

## Not real yet, and who makes it real
| What | Today | Owner |
|---|---|---|
| Fight rules | Play by the old numbers, one tab per element. `server/fight/OldKit` turns sets into that shape. Skills and FightRules hold the final numbers but the rules do not read them yet | 1, then integration deletes `OldKit` |
| Backdraft, Tide Shell, Deflect | Can be owned, bought and put in a set, but have no move | 1 |
| Teams and 12 fighters | The host and client accept them; only two-fighter fights have been played. Arenas other than Plaza Ring have no ground, and the fight screen shows one opponent | 4 |
| Home screen | `client/match/Menu` is temporary so the game can be played in the Match place alone | 6 and 4 |
| Place numbers | 0 in `content/Places`, so `Travel` refuses to move anyone until the places exist in Roblox | integration, with Feras |

## Decisions made here that the plan left open
- An old save's "two most used elements" cannot be known, because usage was never stored: the starting element and the next one owned become the two sets.
- A skill that is no longer in the game is paid back with 1,500 Essence, the lowest price of an advanced skill.
- Old fights were not counted, so they are estimated from experience points (85 a fight).
