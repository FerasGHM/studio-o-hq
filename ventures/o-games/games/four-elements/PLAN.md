# Complete game plan

Status (26 Dec 2026): proposal for Feras, nothing built from it yet. Builders: read README.md (what exists), then this page, then the file for your stream in `plan/`. Where the plan and README disagree, the plan is the target.

**How this plan is organised.** This page defines every concept once and shows how they connect. Each detail file covers one subject and does not repeat another. If two files seem to disagree, this page wins and the detail file is wrong.

## The game in one paragraph
A fighting game with four elements where the arena reacts (fire burns grass, water douses, earth walls, air spreads). You fight with sets: each set is 3 skills and 1 ultimate taken from any elements you own, and you switch between your sets mid-fight. Unlocks add choice, never strength. You join in a temple lobby and choose between the story, battles against other players, and Guardian Fights. Everything you do pays Essence, which you spend on the skills, ultimates and elements you want next.

## Rules that never bend
1. **Unlocks add options, not strength.** No stat upgrades, no cooldown purchases, no skill levels that raise damage. Basic skills must be good enough to win tournaments.
2. **Robux never buys an advantage in a fight.**
3. **Mild maturity.** No blood, no gore, no fear content, no paid random items, no free-text input. A KO is a knock-out: the fighter dissolves into light and respawns.
4. **Phone first.** 30 fps minimum on a mid-range phone in the heaviest moment, 60 target.
5. **Rules stay pure.** `src/shared` has no Roblox APIs and is tested headlessly. Every number lives in a data table.
6. **Original world.** Nothing from Avatar: The Last Airbender or One Punch Man.

## 1. What a player owns
Five kinds of thing. Only the first four matter in a fight.

| Thing | How many exist | What it is | How it is obtained |
|---|---|---|---|
| Element | 4 | Opens that element's skills, ultimates and strike style for purchase. Owning an element does nothing by itself in a fight | First: chosen at the start. Second: free at the end of Story Act I, or 3,000 Essence. Third and fourth: Essence plus mastery (progression.md) |
| Skill | 28 (7 per element: 3 basic, 4 advanced) | A move with a cooldown and an energy cost | Essence |
| Ultimate | 12 (3 per element: 2 basic, 1 Guardian's) | A cinematic move that needs a full ultimate meter | Basic: Essence. Guardian's: beat that temple's Guardian in the story, or 6,000 Essence |
| Set slot | 4 | A set is 3 skills + 1 ultimate, mixed from any owned elements. Sets are switched mid-fight | Slot 1 at the start. Slots 2, 3, 4 at 10, 60 and 150 fights played. Never bought |
| Look | Many | Effect themes, finishers, win poses, emotes, KO sounds, trails, sashes, name plates, auras, titles. No effect on a fight | Robux, or earned (story, Guardian Fights, mastery, rank, season pass, events) |

## 2. What a player earns
Six counters. Each has one job.

| Counter | How it grows | What it is for | Can Robux buy it |
|---|---|---|---|
| **Essence** | Every match in every mode, quests, first clears | The only currency for skills, ultimates and elements | Yes, in packs |
| **Fights played** | Finishing a match in any battle mode, including against the PC | Opens set slots (10, 60, 150), story acts II to IV (5, 15, 30) and ranked play (20) | No |
| **Mastery** (one per element) | Using that element in any mode | Earned colours, auras and a title for that element. Mastery 5 is also required to buy the third and fourth elements | No |
| **Rating** | Winning ranked duels | Rank tier and end-of-season looks | No |
| **Stars** | Story chapter challenges | Story-only looks | No |
| **Season points** | Matches and weekly quests during a season | Season pass tiers (looks and some Essence) | Tiers can be bought |

How a player gets stronger: they do not. They get more options (skills, ultimates, sets), and they get better. What moves a player forward, in order of importance: Essence widens their choices, fights played opens more sets, mastery shows commitment to an element, rating shows skill.

## 3. What a fighter has during a fight
Identical for every player, whatever they own. Numbers in plan/fight.md.

| Resource | What it limits |
|---|---|
| Health | How much damage ends the round |
| Energy | How often skills and set switches can be used. One pool shared by all sets |
| Cooldown | How soon the same skill can be used again |
| Guard meter | How much can be blocked before the guard breaks |
| Ultimate meter | When the ultimate is available. One meter shared by all sets |
| Dash and escape | How often the fighter can dodge, and break out of a combo |

## 4. What a player can do, and what each pays
| Activity | What it is | Opens | Pays |
|---|---|---|---|
| **Story** | 23 chapters, 3 to 4 hours, tailored to the first element | Day one (later acts after 5, 15, 30 fights played) | Essence, the second element, the four Guardian ultimates, story-only looks |
| **Battle** | Versus PC, Duel 1v1 (casual and ranked), Teams 2v2 and 3v3, Brawl (12-player free for all), Crown of Elements | Day one (ranked after 20 fights) | Essence, fights played, rating in ranked |
| **Guardian Fights** | Tough boss fights, solo or with up to 3 friends. Four Guardians at launch, more added regularly. Not connected to the story | Day one | Essence and looks that can only be won |
| **Events** | Limited-time happenings on the Event Ground in the lobby, such as a special Guardian for ten days | When scheduled | A limited look that can only be earned |

Mastery, quests and season points grow in all of them.

## 5. What money buys
| Robux buys | Robux never buys |
|---|---|
| Looks; VIP; Private Server Plus; the season pass; Essence packs and boosts | Set slots, mastery, rating, fights played, stars, story rewards, Guardian Fight rewards, event rewards, anything that changes a fight |

Essence buys skills, ultimates and elements, so a pack skips time. Two things keep that fair: unlocks are options and not strength, and the third and fourth elements also need mastery, which can only be played for.

## 6. Launch limits
Feras (26 Dec) wants the features most likely to make players overpowered held back on purpose and opened one at a time once the game is understood. Each limit below is a config value, changed without a rebuild, and loosened only when win rates at equal rating stay inside 45 to 55%. Proposed, awaiting his confirmation.

| Risk, biggest first | Why it is risky | Limit at launch | Full design it grows into |
|---|---|---|---|
| Number of sets | Every extra set is three more skills in the same fight, and switching cancels recovery, so combos get longer with each set | 2 sets. Slot 2 at 10 fights | 4 sets (slots at 60 and 150 fights) |
| Combo length and damage | Switch-cancels can chain skills from different sets into one long combo | Permanent: a combo ends in a knockdown after 6.5 s (existing) and the escape exists. Added: one combo can remove at most 45% of health | The 45% cap may rise; the time limit stays |
| Stacked defence | Three defensive skills in a set, or six across two sets, make a fighter nearly unhittable | One Defend skill per set | Open |
| Stacked guard-breaks | A set of only Break skills makes guarding pointless, which removes the main defence of new players | One Break skill per set | Open |
| Stacked traps and pulls | Pulling a fighter back into a trap again and again holds them in place | One Trap skill per set | Open |
| Sandstorm | Hiding fighters and removing target lock is the hardest skill to balance, above all on phones | Not available at launch (27 skills) | Added once tested in private servers |
| Ultimates chained by a team | Three teammates using ultimates in a row on one player removes them with no answer | Permanent: a fighter who was held in an ultimate scene cannot be caught by another ultimate for 5 s | Stays |
| Bought Essence | Unlocks are not strength, but prices and pace are untested, and a wrong price cannot be taken back once people have paid | No Essence packs, no Double Essence boost and no Essence in the Starter Pack for the first season (8 weeks). Looks, VIP, Private Server Plus and the season pass sell from day one | Packs and boosts as in shop.md |

## The detail files
| File | Subject |
|---|---|
| [plan/fight.md](plan/fight.md) | How a fight works: buttons, the six resources, sets and switching, strikes, defence, every skill and ultimate |
| [plan/progression.md](plan/progression.md) | The first five minutes, every Essence payout and price, set slots, mastery, titles, rank, quests |
| [plan/story.md](plan/story.md) | Premise, characters, every chapter and Guardian, rewards, gates |
| [plan/modes.md](plan/modes.md) | Every battle mode, Guardian Fights, events, arenas, matchmaking, bots |
| [plan/lobby.md](plan/lobby.md) | The plaza, the temples, the Event Ground, the menu |
| [plan/shop.md](plan/shop.md) | Passes, the season pass, every look type and price, Essence packs, limited and VIP drops |
| [plan/build.md](plan/build.md) | Animation and feel, technical design, scale, all-ages, build streams, sources |

## Decisions by Feras (26 Dec)
Sets are switched mid-fight. The story ships at launch, takes 3 to 4 hours, and unlocks only the second element; the third and fourth cost Essence and are expensive. Later story acts open after 5, 15 and 30 fights. Guardian Fights is its own mode, not linked to the story, open from day one, tough, with a fixed starting roster and a reward per Guardian, and it gets new Guardians regularly. The lobby has an empty area where limited-time events take place. Animation is done in-house. Styles are for later. There are VIP items and limited items that drop regularly. Every item is spelled out.

## Later, in this order
Hidden Elements (hide and seek mode), skill Forms (two side-grade versions of each skill), styles (one trade-off perk per player), public 4v4 and 5v5 queues, Elemental Storm (30 to 50 player event).
