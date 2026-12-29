# Four-element fighting game (Roblox, working title)

Owner's brief (Feras, 25 Dec 2026): four elements only; unlock several and mix their moves without fusing them; simple to start, deep for experts, also on phones; a comprehensive reactive arena; strong bots for launch; animation reference is The Strongest Battlegrounds; high quality, no AI slop. Do not copy Avatar: The Last Airbender's look or names.

## Design
- **One set of buttons, four meanings.** Strike, guard, dash, three skills, ultimate. Switching element changes all of them. 16 strikes, 24 skills (some change in the air), 12 ultimates.
- **Expert layer.** Switching after a landed hit cancels its recovery (costs energy), so combos cross elements. Perfect guard, air versions, arena reactions and picking 3 of 6 skills and 1 of 3 ultimates per element add depth. Dash after a launch flies up for an air combo; the last air strike slams the enemy down.
- **No infinites.** Damage and stun shrink through a combo, a time limit forces a knockdown, and the victim has an escape dash.
- **Reactions.** Fire ignites grass and wood and boils water to steam; water douses and soaks; earth makes mud, dust and walls; air spreads fire and clears steam. Burning never lands the KO.
- **Progression.** Essence buys skills, ultimates, elements and the second set; nothing makes a fighter stronger. `src/shared/economy`, plan/progression.md.
- **Bots.** `Brain.luau` presses the same inputs as a player, on delayed information (0.55 s Novice to 0.25 s Master).

## Code
Three places (`places/lobby`, `match`, `story`) share `src/shared`, `src/server/common` and `src/client/common`. **Builders start with [src/shared/api/README.md](src/shared/api/README.md)**: who owns which folder, what each part can rely on, and what is not real yet.

- Everything the automatic checks run: `tests/all.sh` (builds the places, then all tests). One stream: `tests/all.sh economy`.
- One place: `rojo build places/match/default.project.json -o build/match.rbxl`
- Test build with the `Dev` controls: `rojo build places/match/test.project.json -o build/Test.rbxl`. Release builds do not contain `src/dev`.
- Rules and balance: `lune run tests/rules/run 200 rules`, `... ladder`, `... balance`
- The Match place alone is the whole playable game until the lobby exists.

## State
- 25 Dec: rules, bots and progression tested headlessly. First Studio run: a full round (menu, fight, result, menu) works on desktop and on an emulated iPhone 16, with a clean console. R15 joints are `AnimationConstraint`s and bend the right way.
- `Dev` `try` measures any move on a still target in Studio: damage, height, push, ground changes.
- Close the place in Studio before `rojo build`, or Studio overwrites the build when it closes.
- Known gaps: sounds were balanced by measurement, not by ear; no shop; other players' attacks still arrive with network delay; PvP latency untested.
- Next: judge animation against the reference, compare with `generate_animation`, real-device phone check, then the Auditor gate.
- Sound: every clip is listed in CREDITS.md. `src/client/fx/Sfx.luau` trims, balances and preloads them.
- Response: `src/shared/rules/Guess.luau` shows your own moves before the server answers; `tests/run guess` checks it against delay.
- Lesson: `src/shared/rules/Lesson.luau` runs inside the first fight (six steps) and once more when a second element unlocks; `src/client/common/Coach.luau` shows it. `Brain.Gentle` is that first opponent.

## Before the public launch
Collected from the streams; the integration owner keeps this list.
- Add the live experience and its start place's number to `src/shared/content/Places.luau`. The match and story places are found by name, so their names must contain "Match" and "Story".
- Create the products with `tools/products/create.py`, after Feras's go-ahead (`tests/shop/PRODUCTS.md`).
- Build the public files with `tools/release.sh`: it sets `LAUNCHED` (no ALL POWERS, no START OVER) and checks the finished files. The source keeps it off, so `build/` stays the private test version; product numbers must only go out in the public files. First choose the limited items on sale (`LIMITED` in `src/shared/content/Looks.luau`).
- Run `lune run tests/platform/run-load.luau 60` with nothing else running; only then is the 8 ms server step judged strictly.
- `removalMoving` in live settings stays off until honest players' `Guard.points(player)` (second value) has been read in real matches and stays under about 50.
