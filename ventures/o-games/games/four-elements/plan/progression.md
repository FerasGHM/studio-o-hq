# Progression

The concepts (what a player owns and earns) are defined in PLAN.md sections 1 and 2. This file holds the numbers. It replaces the level table in `src/shared/Progress.luau`. Old saves migrate: everything already owned stays owned, each owned element becomes one set, and levels convert to Essence at 300 per level.

## First five minutes
1. A new player lands in the Choice Room, not the lobby. Four fighters each loop a 6-second demonstration of one element. Walk to one to try its strikes and three basic skills on a dummy. No timer.
2. Confirm the element. Pick 2 of its 3 basic skills (each shown as a 3-second clip with its job in one line). Pick 1 of its 2 basic ultimates the same way.
3. The story prologue: a guided first fight against the gentle bot (existing `Lesson`, six steps), ending on the ultimate.
4. The reward screen pays 150 Essence. The mentor walks the player to the Altar of Skills in their temple, where the third basic skill costs exactly 150.
5. The lobby opens with Quick Play highlighted.

Target: first hit landed within 60 seconds of joining, lobby reached within 5 minutes.

## Essence: earning
| Source | Essence |
|---|---|
| Duel or Teams match | 60 for a loss, 120 for a win |
| Performance bonuses in a Duel or Teams match, 10 each | 5 or more arena reactions; 2 or more perfect guards or defensive skills that worked; a combo of 8 or more hits; 3 or more different skills landed |
| Versus PC | 60% of the two rows above against a bot at or above the level the game suggests for the player; 20% against an easier bot |
| Brawl | 25 for each minute in which the player landed a hit, plus 15 per KO; at most 160 per 8-minute round |
| First win of the day | +200 |
| Daily quests (3 a day) | 150 each |
| Weekly quests (3 a week) | 600 each |
| Story chapter, first clear | Ordinary chapter 300; mid-boss and Ash duels 600; temple Guardian 1,500; prologue 150; the last chapter 2,000. About 17,000 across one play-through |
| Story chapter, replay | 50 |
| Guardian Fight, first clear of each Guardian at each level | Challenger 1,000, Champion 1,500, Legend 2,500 |
| Guardian Fight, repeat clear | 120 |
| Season pass, free track | 6,000 across a season |
| Multipliers on match earnings | Party with a friend +10%; VIP +20%; Double Essence boost x2 (shop.md) |

Target: about 2,000 an hour for an active player, in every mode; no mode may pay more than 2,500 an hour in the economy run. Leaving early pays nothing. A player who does not move for 30 s is removed.

## Essence: prices
Elements and the second set come from the story, so Essence is mainly for skills and ultimates.

| Item | Essence | Other requirement |
|---|---|---|
| Third basic skill of the first element | 150 | |
| Second basic ultimate of the first element | 400 | |
| Third basic skill of a later element | 1,000 | |
| Each basic ultimate of a later element | 2,500 | |
| Advanced skills (8 at launch, 8 more in drops), priced by how many the player already owns | 1,500, 2,000, 2,500, 3,000, 3,500, then 4,000 each | |
| The second set slot without beating a temple Guardian | 5,000 | |
| An element without beating its temple Guardian | 3,000 for the second, 10,000 for the third, 20,000 for the fourth | Third: Mastery 5 in one element. Fourth: Mastery 5 in two |
| One look from the weekly shop shelf, marked with the Essence sign (shop.md) | 8,000 to 15,000 | |
| A Guardian's ultimate without beating that Guardian. This is also how a player gets their own element's Guardian ultimate, on sale from the start | 6,000 | Owning that element |

Every element arrives with its strike style and 2 of its basic skills (player's choice) and no basic ultimate. Won in the story, it also comes with its Guardian's ultimate. If a player already bought an element or the second set and then wins it in the story, the Guardian pays back the Essence they spent on it.

Why the mastery requirement on bought elements: Essence can be bought with Robux, so price alone would let a player skip the temples on day one. Mastery 5 takes about 65 fights with one element and cannot be bought.

## Pace targets
Checked by the headless economy run, then by live data. Hours are total time played by someone who plays both story and battles.

| Moment | Target |
|---|---|
| Third basic skill | 5 minutes |
| Second ultimate | 30 minutes |
| First temple played: second element, its Guardian's ultimate and the second set | About 2 hours |
| Second temple played: third element | About 4.5 hours (needs 15 fights) |
| Third temple played: fourth element | About 7.5 hours (needs 30 fights) |
| Story finished: Harmony aura and title | About 8 hours played in total, of which about 5 are story |
| Everything on sale at launch | About 20 hours |
| The eight dropped skills | About 2 hours each, one every two weeks |

After that the reasons to play are mastery, seasons, Guardian Fights and limited drops.

## Skill drops
At launch 20 skills and all 12 ultimates are in the game. The other eight skills arrive one at a time, every second Friday, at that element's Altar of Skills, at the normal advanced-skill price. There is nothing else to spend Essence on in between, so nobody can buy far ahead of the game.

| Drop | Week after launch | Skill | Element |
|---|---|---|---|
| 1 | 2 | Firebomb | Fire |
| 2 | 4 | Frost Lance | Water |
| 3 | 6 | Boulder Charge | Earth |
| 4 | 8 | Cyclone | Air |
| 5 | 10 | Solar Ring | Fire |
| 6 | 12 | Maelstrom | Water |
| 7 | 14 | Vacuum | Air |
| 8 | 16 | Sandstorm | Earth |

Each drop is switched on by a config value and can be held back a cycle if the balance numbers for the previous one are not settled. After drop 8 come set slots 3 and 4, and then new skills beyond the 28.

## Set slots
Slot 1 at the start. Slot 2 free on beating the Guardian of the first temple played in the story, or 5,000 Essence for a player who skips the story. Slots 3 and 4 are not in the game at launch.

Why 5,000: it sits between the second element (3,000) and the third (10,000). A battle-only player reaches the second element after about 1.5 hours and the second set after about 4, by which time they own the five or six skills needed to fill two sets. The story gives both in about 2 hours, so the story stays the better route.

## Mastery
One track per element. 10 points for each match or chapter in which that element's skills were used, plus 1 for each of its skills that landed.

| Level | Points | Reward |
|---|---|---|
| 2 | 100 | Element badge on the player card |
| 3 | 300 | Aura stage 1: glow on the hands while attuned to that element |
| 5 | 1,000 (about 65 fights) | Second colour for that element's effects, switchable: Fire gold, Water teal, Earth jade, Air violet. Counts toward buying the third and fourth elements with Essence |
| 7 | 2,500 | Aura stage 2: full-body aura while attuned |
| 9 | 5,000 | Entrance: a 2-second element flourish when a match starts |
| 10 | 8,000 (about 30 hours with that element) | Title "Master of Fire" (or Water, Earth, Air); master colour: Fire white-blue, Water glowing indigo, Earth obsidian with gold veins, Air storm-grey with flickers; the player's name on that temple's Mastery Hall wall |

Mastery colours are never sold, so they always mean time spent.

## Titles from how you play
Recalculated after every match from the player's last 50 fights. A title is earned by being in the top 15% of all players on its measure. The player shows one earned title over their head and on result screens.

| Title | Measure |
|---|---|
| Skybreaker | Share of damage dealt in air combos |
| Stonewall | Perfect guards per fight |
| Trickster | Defensive skills that worked per fight |
| Firestarter | Ground set alight per fight |
| Rainmaker | Fires put out per fight |
| Worldshaper | Arena reactions per fight |
| Whirlwind | Set switches inside combos per fight |
| Finisher | Share of KOs made with ultimates |
| Comeback Kid | Wins from below 25% health |
| Untouchable | Rounds won without being hit |
| Duelist | 1v1 win rate (at least 30 duels) |
| Wingmate | Assists per Teams match |

## Quests
- **Daily, three drawn at 00:00 UTC, never two of the same kind:** win 2 matches; play 3 matches in any mode; land 15 skills of a named element; cause 20 arena reactions; perfect guard 5 times; land 3 ultimates; play 1 Teams match; play 1 story chapter or Guardian Fight; win a match using two sets; score 5 KOs in Brawl.
- **Weekly, three drawn on Monday:** win 15 matches; play 5 matches in each of two named modes; finish 3 story chapters or Guardian Fights; reach a 12-hit combo; play 10 matches in a party; beat any Guardian at Champion level.
