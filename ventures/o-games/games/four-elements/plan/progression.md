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
| Versus PC | 60% of the two rows above |
| Brawl and Crown of Elements | 25 per minute played, plus 15 per KO or per 10 seconds holding the Crown; at most 160 per match |
| First win of the day | +200 |
| Daily quests (3 a day) | 150 each |
| Weekly quests (3 a week) | 600 each |
| Story chapter, first clear | 500 (prologue 150, Guardian chapters 1,000, last chapter 2,000); 14,650 in total |
| Story chapter, replay | 50 |
| Guardian Fight, first clear of each Guardian at each level | Challenger 1,000, Champion 1,500, Legend 2,500 |
| Guardian Fight, repeat clear | 120 |
| Season pass, free track | 6,000 across a season |
| Multipliers on match earnings | Party with a friend +10%; VIP +20%; Double Essence boost x2 (shop.md) |

Target: about 2,000 an hour for an active player. Leaving early pays nothing. A player who does not move for 30 s is removed.

## Essence: prices
Elements and the second set come from the story, so Essence is mainly for skills and ultimates.

| Item | Essence | Other requirement |
|---|---|---|
| Third basic skill of the first element | 150 | |
| Second basic ultimate of the first element | 400 | |
| Third basic skill of a later element | 1,000 | |
| Each basic ultimate of a later element | 2,500 | |
| Advanced skills (8 at launch, 8 more in drops), priced by how many the player already owns | 1,500, 2,000, 2,500, 3,000, 3,500, then 4,000 each | |
| An element without beating its temple Guardian | 3,000 for the second, 10,000 for the third, 20,000 for the fourth | Third: Mastery 5 in one element. Fourth: Mastery 5 in two |
| A Guardian's ultimate without beating that Guardian | 6,000 | Owning that element |

Every element arrives with its strike style and 2 of its basic skills (player's choice) and no basic ultimate. Won in the story, it also comes with its Guardian's ultimate. If a player already bought an element and then beats its temple, the Guardian pays back what they spent on it.

Why the mastery requirement on bought elements: Essence can be bought with Robux, so price alone would let a player skip the temples on day one. Mastery 5 takes about 65 fights with one element and cannot be bought.

## Pace targets
Checked by the headless economy run, then by live data. Hours are total time played by someone who plays both story and battles.

| Moment | Target |
|---|---|
| Third basic skill | 5 minutes |
| Second ultimate | 30 minutes |
| First temple Guardian beaten: its ultimate | About 1 hour |
| Second temple beaten: second element and second set | About 2.5 hours (needs 5 fights played) |
| Third temple beaten: third element | About 5 hours (needs 15 fights) |
| Fourth temple beaten: fourth element | About 8 hours (needs 30 fights) |
| Story finished | About 9 hours played in total, of which 3 to 4 are story |
| Everything on sale at launch | About 20 hours |
| The eight dropped skills | About 2 hours each, one every two weeks |

After that the reasons to play are mastery, rank, seasons, Guardian Fights, events and limited drops.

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
Slot 1 at the start. Slot 2 on beating the second temple's Guardian in the story; this is the only way to get it. Slots 3 and 4 are not in the game at launch.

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

## Rank
- Ranked Duel 1v1 only at launch. Opens at 20 fights played.
- Rating is Glicko-2, shown as tiers: Initiate, Adept, Warden, Sage, Master, each with three divisions, then Legend (the top 500).
- Seasons last 8 weeks, the same 8 weeks as the season pass. At season end ratings move halfway back toward the middle.
- Season-end rewards: a name plate in the colour of the highest tier reached; Legend players get that season's Legend aura.

## Quests
- **Daily, three drawn at 00:00 UTC, never two of the same kind:** win 2 matches; play 3 matches in any mode; land 15 skills of a named element; cause 20 arena reactions; perfect guard 5 times; land 3 ultimates; play 1 Teams match; play 1 story chapter or Guardian Fight; win a match using two sets; score 5 KOs in Brawl. One can be re-rolled each day for free.
- **Weekly, three drawn on Monday:** win 15 matches; play 5 matches in each of two named modes; earn 3 stars in any 3 story chapters; reach a 12-hit combo; hold the Crown for 120 seconds in total; play 10 matches in a party; beat any Guardian at Champion level.
