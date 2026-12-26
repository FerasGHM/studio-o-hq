# Bots that really fight, and a judge who watches every screen

Two to twelve bots fight through the real server, the real client and the real drawing code. Every player has their
own pretend Roblox, so a blow, a push and a body reach each screen as late as they would over a real connection.
The judge knows what each move must visibly do and compares it with every screen, picture by picture.

| | |
|---|---|
| Many random fights | `lune run tests/hits/many.luau <first seed> <how many> [seconds]` |
| The same on every core | `tests/hits/batch.sh <folder> <first seed> <per core> [seconds] [kind]` |
| One move in tiny steps of distance, angle and height | `tests/hits/trials.sh <folder> <first seed> <per core> [move]` |
| One moment, picture by picture | `lune run tests/hits/look.luau fight <seed> - <screen> <fighter> <from> <to>` |
| The same moment on the server: places, states, protection, walls | `lune run tests/hits/rules.luau <seed> - <from> <to> <fighter> [fighter…]` |
| What each move must do | `EXPECT.md`, made by `lune run tests/hits/table.luau` |
| What was found, by cause and owner | `CAUSES.md` |

A seed always gives the same fight on the same version of the game. After a change the same seed goes another way, so
compare the counts of two versions over the same seeds.

What it cannot show: frame rate, how good a pose looks, Roblox's own physics (walls pushing bodies out, stairs) and touch.

Before calling something a cause, look at one case picture by picture: several first counts were faults of the test.
Files: `screens.luau` the separate screens, `fight.luau` a random fight, `expect.luau` the rules' answer, `judge.luau` the comparison.
