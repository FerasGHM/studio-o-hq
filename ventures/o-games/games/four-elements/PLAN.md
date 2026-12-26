# Complete game plan

Status (26 Dec 2026): proposal for Feras, nothing built from it yet. Builders: read README.md (what exists), then this page, then the file for your stream in `plan/`. Where the plan and README disagree, the plan is the target.

Decided by Feras on 26 Dec: sets are switched mid-fight; the story ships at launch; animation is done in-house (an animator only if nothing works); styles (a per-player trade-off perk) are left for later; every item in the plan must be spelled out, not named as a concept; there are VIP items and limited items that drop regularly; the story takes 3 to 4 hours; hard Guardians are their own mode with new ones dropping now and then and rewards that cannot be bought (its details in plan/story.md still await his confirmation).

## The game in one paragraph
A fighting game with four elements where the arena reacts (fire burns grass, water douses, earth walls, air spreads). You fight with sets: each set is 3 skills and 1 ultimate taken from any elements you own, and you switch between your sets mid-fight. Your strikes take the element of the last skill you used. Unlocks add choice, never strength. You join in a temple lobby, play a story that wakes four Guardians, battle other players, earn Essence and spend it on what you want next.

## Rules that never bend
1. **Unlocks add options, not strength.** No stat upgrades, no cooldown purchases, no skill levels that raise damage. The basic skills must be good enough to win tournaments.
2. **Robux never buys an advantage in a fight.** Set slots, mastery, rank and story rewards cannot be bought at all.
3. **Mild maturity.** No blood, no gore, no fear content, no paid random items, no free-text input. A KO is a knock-out: the fighter dissolves into light and respawns.
4. **Phone first.** 30 fps minimum on a mid-range phone in the heaviest moment, 60 target. Every screen works with thumbs.
5. **Rules stay pure.** `src/shared` has no Roblox APIs and is tested headlessly. Every number lives in a data table.
6. **Original world.** Nothing from Avatar: The Last Airbender or One Punch Man (names, looks, moves).

## The detail files
| File | What it settles |
|---|---|
| [plan/fight.md](plan/fight.md) | Buttons, sets, switching and its fairness rules, strikes, defence, all 28 skills and 12 ultimates with their jobs |
| [plan/progression.md](plan/progression.md) | First five minutes, Essence earn and spend tables, set slots, mastery stages, titles, ranks, quests |
| [plan/shop.md](plan/shop.md) | VIP, Private Server Plus, season pass tier by tier, every item type with launch items and prices, Essence packs, limited and VIP drops, free rewards |
| [plan/story.md](plan/story.md) | Premise, all 23 chapters (3 to 4 hours), the four Guardian fights, the finale, every reward, gates, replay, and Guardian Fights as its own mode |
| [plan/modes-lobby.md](plan/modes-lobby.md) | Rules of each battle mode, arenas, matchmaking, bots, the lobby layout station by station |
| [plan/build.md](plan/build.md) | Animation and feel, technical design, scale, all-ages, build streams, stage gates, sources |

## What ships when
- **Launch:** everything in the detail files except what is marked "later".
- **Later, in this order:** Hidden Elements (hide and seek mode), skill Forms, styles, public 4v4 and 5v5 queues, Elemental Storm (30 to 50 player event).
