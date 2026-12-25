# Four-element fighting game (Roblox, working title)

Owner's brief (Feras, 25 Dec 2026): four elements only; unlock several and mix their moves without fusing them; simple to start, deep for experts, also on phones; a comprehensive reactive arena; strong bots for launch; animation reference is The Strongest Battlegrounds; high quality, no AI slop. Do not copy Avatar: The Last Airbender's look or names.

## Design
- **One set of buttons, four meanings.** Strike, guard, dash, three skills, ultimate. Switching element changes all of them. 16 strikes, 24 skills (some change in the air), 12 ultimates.
- **Expert layer.** Switching after a landed hit cancels its recovery (costs energy), so combos cross elements. Perfect guard, air versions, arena reactions and picking 3 of 6 skills and 1 of 3 ultimates per element add depth. Dash after a launch flies up for an air combo; the last air strike slams the enemy down.
- **No infinites.** Damage and stun shrink through a combo, a time limit forces a knockdown, and the victim has an escape dash.
- **Reactions.** Fire ignites grass and wood and boils water to steam; water douses and soaks; earth makes mud, dust and walls; air spreads fire and clears steam. Burning never lands the KO.
- **Progression.** Start: 1 element, 2 skills. Ultimate at level 4, elements at 5, 10 and 15, extra ultimates from 6, everything by 30. `Progress.luau`.
- **Bots.** `Brain.luau` presses the same inputs as a player, on delayed information (0.55 s Novice to 0.25 s Master).

## Code
`src/shared` rules with no Roblox APIs (except `Net` and `Push`), `src/server` hosting and saves, `src/client` animation, effects, HUD, menus.

- Release build: `rojo build -o build/FourElements.rbxl`
- Test build with the `Dev` controls: `rojo build test.project.json -o build/Test.rbxl`. The release build does not contain `src/dev`.
- Syntax: `lune run tests/syntax`
- Rules and balance: `lune run tests/run 200 rules`, `... ladder`, `... balance` (run in parallel, about 25 s)

## State
- 25 Dec: rules, bots and progression tested headlessly. First Studio run: a full round (menu, fight, result, menu) works on desktop and on an emulated iPhone 16, with a clean console. R15 joints are `AnimationConstraint`s and bend the right way.
- `Dev` `try` measures any move on a still target in Studio: damage, height, push, ground changes.
- Close the place in Studio before `rojo build`, or Studio overwrites the build when it closes.
- Known gaps: sounds were balanced by measurement, not by ear; no shop; other players' attacks still arrive with network delay; PvP latency untested.
- Next: judge animation against the reference, compare with `generate_animation`, real-device phone check, then the Auditor gate.
- Sound: every clip is listed in CREDITS.md. `src/client/Sfx.luau` trims, balances and preloads them.
- Response: `src/shared/Guess.luau` shows your own moves before the server answers; `tests/run guess` checks it against delay.
- Lesson: `src/shared/Lesson.luau` runs inside the first fight (six steps) and once more when a second element unlocks; `src/client/Coach.luau` shows it. `Brain.Gentle` is that first opponent.
