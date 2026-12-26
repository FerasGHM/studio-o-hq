# The first version of the game

Status (26 Dec 2026): proposal for Feras, nothing built from it yet. This describes the first version of the game and nothing after it. Builders: read README.md (what exists), then this page, then the file for your stream in `plan/`. Where the plan and README disagree, the plan is the target.

**How this plan is organised.** This page defines every concept once and shows how they connect. Each detail file covers one subject and does not repeat another. If two files seem to disagree, this page wins and the detail file is wrong.

## The game in one paragraph
A fighting game with four elements where the arena reacts (fire burns grass, water douses, earth walls, air spreads). You fight with sets: each set is 3 skills and 1 ultimate taken from any elements you own, and you switch between your two sets mid-fight. Unlocks add choice, never strength. You join in a temple lobby and choose between the story, battles against other players, and Guardian Fights. Everything you do pays Essence, which you spend on the skills, ultimates and elements you want next.

## Rules that never bend
1. **Unlocks add options, not strength.** No stat upgrades, no cooldown purchases, no skill levels that raise damage. Basic skills must be good enough to win.
2. **Robux never buys strength.** Everything Essence buys is an option, not a stronger fighter. The second set is the one purchase that widens what a player can do inside a fight, so matches are made between players with the same number of sets (plan/modes.md).
3. **Mild maturity.** No blood, no gore, no fear content, no paid random items, no free-text input. A KO is a knock-out: the fighter dissolves into light and respawns.
4. **Phone first.** 30 fps minimum on a mid-range phone in the heaviest moment, 60 target.
5. **Rules stay pure.** `src/shared` has no Roblox APIs and is tested headlessly. Every number lives in a data table.
6. **Original world.** Nothing from Avatar: The Last Airbender or One Punch Man.

## 1. What a player owns
Five kinds of thing. Only the first four matter in a fight.

| Thing | How many exist | What it is | How it is obtained |
|---|---|---|---|
| Element | 4 | Opens that element's skills, ultimates and strike style for purchase. Owning an element does nothing by itself in a fight | First: chosen at the start. The other three: each is won by beating that element's temple Guardian in the story (the player's own temple is not played). A player who skips the story can buy them with Essence, the third and fourth also needing mastery (progression.md) |
| Skill | 20 (5 per element: 3 basic, 2 advanced) | A move with a cooldown and an energy cost | Essence |
| Ultimate | 12 (3 per element: 2 basic, 1 Guardian's) | A cinematic move that needs a full ultimate meter | Basic: Essence. Guardian's: beat that temple's Guardian in the story, or 6,000 Essence (the only way for the player's own element, whose temple they do not play) |
| Set slot | 2 | A set is 3 skills + 1 ultimate, mixed from any owned elements. Sets are switched mid-fight | Slot 1 at the start. Slot 2 free on beating the first temple the player plays in the story, or 5,000 Essence |
| Look | Listed in shop.md, story.md, modes.md and progression.md | Effect themes, finishers, win poses, emotes, trails, auras, titles. No effect on a fight | Robux (the first five kinds), or earned in the story, Guardian Fights and mastery (all seven kinds) |

## 2. What a player earns
Three counters. Each has one job.

| Counter | How it grows | What it is for | Can Robux buy it |
|---|---|---|---|
| **Essence** | Every match in every mode, daily quests, first clears | The only currency for skills, ultimates, elements and the second set | Yes, in packs |
| **Fights played** | Finishing a match in any battle mode, including against the PC | Opens the second and third story temples (15 and 30) | No |
| **Mastery** (one per element) | Using that element in any mode | Earned colours, auras and a title for that element. Mastery 5 is also required to buy the third and fourth elements with Essence in place of winning them in the story | No |

How a player gets stronger: they do not. They get more options (skills, ultimates, the second set), and they get better. What moves a player forward, in order of importance: the story opens the elements and the second set, Essence fills them with skills and ultimates, mastery shows commitment to an element.

## 3. What a fighter has during a fight
Identical for every player, whatever they own. Numbers in plan/fight.md.

| Resource | What it limits |
|---|---|
| Health | How much damage ends the round |
| Energy | How often skills and set switches can be used. One pool shared by both sets |
| Cooldown | How soon the same skill can be used again |
| Guard meter | How much can be blocked before the guard breaks |
| Ultimate meter | When the ultimate is available. One meter shared by both sets |
| Dash and escape | How often the fighter can dodge, and break out of a combo |

## 4. What a player can do, and what each pays
| Activity | What it is | Opens | Pays |
|---|---|---|---|
| **Story** | Three temples of about 1.5 hours each and a finale, about 5 hours, tailored to the first element | From the start (the second and third temples after 15 and 30 fights played) | Essence, the three other elements, the second set, three Guardian ultimates, story-only looks |
| **Battle** | Versus PC, Duel 1v1, Teams 2v2 and 3v3, Brawl (12-player free for all) | From the start | Essence, fights played |
| **Guardian Fights** | Tough boss fights against four Guardians, solo or with up to 3 friends. Not connected to the story | From the start | Essence and looks that can only be won |

Mastery and daily quests grow in all of them.

## 5. What money buys
| Robux buys | Robux never buys |
|---|---|
| Looks; VIP; Private Server Plus; the Starter Pack; Essence packs and a one-hour boost | Mastery, fights played, story rewards, Guardian Fight rewards, anything that changes a fight |

Essence buys skills, ultimates and elements, so a pack skips time. Buying is not capped. Four things keep it fair: unlocks are options and not strength; the story is the free and faster way to the elements and the second set; the Essence route to the third and fourth elements also needs mastery, which cannot be bought; and matches are made between players with the same number of sets.

## 6. How it stays balanced
Balance comes from the fight itself: everyone has the same defence, everything strong can be seen coming and has an answer, every combo ends by itself, and strong choices cost something else. Limits exist only for extreme cases. The reasoning and the answer to each threat are in plan/balance.md.

## The detail files
| File | Subject |
|---|---|
| [plan/fight.md](plan/fight.md) | How a fight works: buttons, the six resources, sets and switching, strikes, defence, every skill and ultimate |
| [plan/progression.md](plan/progression.md) | The first five minutes, every Essence payout and price, daily quests, mastery, titles |
| [plan/story.md](plan/story.md) | Premise, characters, every chapter and Guardian, rewards, gates |
| [plan/modes.md](plan/modes.md) | Every battle mode, Guardian Fights, arenas, matchmaking, bots |
| [plan/lobby.md](plan/lobby.md) | The plaza, the temples, the empty Event Ground, the menu |
| [plan/shop.md](plan/shop.md) | VIP, Private Server Plus, every look and price, Essence packs, the limited items |
| [plan/balance.md](plan/balance.md) | How other games stay balanced, the answer to every threat, the few limits that remain |
| [plan/build.md](plan/build.md) | Animation and feel, technical design, scale, all-ages, build streams, sources |

## Decisions by Feras (26 Dec)
This plan covers the first version only. Sets are switched mid-fight, and there are two. The story is 1.5 hours per temple and each temple unlocks its element; a player does not play their own element's temple; the temple Guardians are really tough; the second set comes with the first temple played. The second set and the elements can also be bought with Essence by players who skip the story. There is no ranked play, no special battle mode and no limited-time event; the lobby keeps an empty area for events. Guardian Fights is its own mode, not linked to the story, open from the start, tough, with four Guardians and a reward per Guardian, played alone or with friends and scaled to the number of players. Daily quests are in, tailored to each player's progress. Animation is done in-house. Balance comes from the fight design, with limits only for extreme cases and a way out of every combo and trap. There is no limit on elements. Essence is sold with no cap on buying. There are VIP items and limited items. Every item is spelled out.
