# Progression

The concepts (what a player owns and earns) are defined in PLAN.md sections 1 and 2. This file holds the numbers. It replaces the level table in `src/shared/Progress.luau`. Old saves migrate: everything already owned stays owned, each owned element becomes one set (the two most used are kept as sets), and levels convert to Essence at 300 per level.

## First five minutes
1. A new player lands in the Choice Room, not the lobby. Four fighters each loop a 6-second demonstration of one element. Walk to one to try its strikes and three basic skills on a dummy. No timer.
2. Confirm the element. Pick 2 of its 3 basic skills (each shown as a 3-second clip with its job in one line). Pick 1 of its 2 basic ultimates the same way.
3. The story prologue: a guided first fight against the gentle bot (existing `Lesson`, six steps), ending on the ultimate. In this fight the screen shows only three bars: health, energy and the ultimate meter. The guard meter appears the first time the player guards, and the cooldown rings the first time a skill is used.
4. The reward screen pays 150 Essence. The mentor walks the player to the Altar of Skills in their temple, where the third basic skill costs exactly 150.
5. The lobby opens with Quick Play highlighted.

Target: first hit landed within 60 seconds of joining, lobby reached within 5 minutes.

## Essence: earning
| Source | Essence |
|---|---|
| Duel or Teams match | 80 for a loss, 160 for a win |
| Versus PC | 60% of the row above against a bot at or above the level the game suggests for the player; 20% against an easier bot |
| Brawl | 20 for each minute in which the player landed a hit, plus 20 per KO; at most 240 per 8-minute round |
| Daily quests (3 a day, below) | 150 each |
| Story chapter, first clear | Ordinary chapter 300; mid-boss and Ash duels 600; temple Guardian 1,500; prologue 150; the last chapter 2,000. About 17,000 across one play-through |
| Story chapter, replay | 50 |
| Guardian Fight, first clear of each Guardian at each level | Challenger 1,000, Champion 1,500, Legend 2,500 (20,000 for all twelve) |
| Guardian Fight, repeat clear | 120 |
| Multipliers on match earnings | Party with a friend +10%; VIP +20%; the one-hour Double Essence boost x2 (shop.md) |

Assumption behind the numbers: a Duel or Teams match takes about 4 minutes with its wait, so about 15 an hour, half of them won: about 1,800 Essence an hour. Brawl and Versus PC come out between 1,500 and 1,800. No mode may pay more than 2,500 an hour in the economy run. Leaving early pays nothing. A player who does not move for 30 s is removed.

## Essence: prices
Elements and the second set come from the story, so Essence is mainly for skills and ultimates.

| Item | Essence | Other requirement |
|---|---|---|
| Third basic skill of the first element | 150 | |
| Second basic ultimate of the first element | 400 | |
| Third basic skill of a later element | 1,000 | |
| Each basic ultimate of a later element | 2,500 | |
| Advanced skills (8), priced by how many the player already owns | 1,500, 2,000, 2,500, 3,000, 3,500, then 4,000 each | |
| The second set slot without beating a temple Guardian | 5,000 | |
| An element without beating its temple Guardian | 3,000 for the second, 10,000 for the third, 20,000 for the fourth | Third: Mastery 5 in one element. Fourth: Mastery 5 in two |
| A Guardian's ultimate without beating that Guardian. This is also how a player gets their own element's Guardian ultimate | 6,000 | Owning that element |

Everything a story player needs to buy to own the whole game adds up to 49,050 Essence: 550 for the first element, 18,000 for the other three elements' third skills and basic ultimates, 24,500 for the eight advanced skills, 6,000 for their own Guardian's ultimate.

Every element arrives with its strike style and 2 of its basic skills (player's choice) and no basic ultimate. Won in the story, it also comes with its Guardian's ultimate. If a player already bought an element or the second set and then wins it in the story, the Guardian pays back the Essence they spent on it.

Why the mastery requirement on bought elements: Essence can be bought with Robux, so price alone would let a player skip the temples at once. Mastery 5 takes about 65 fights with one element and cannot be bought.

Why 5,000 for the second set: it sits between the second element (3,000) and the third (10,000). A battle-only player reaches the second element after about 2 hours and the second set after about 4.5, by which time they own the five or six skills needed to fill two sets. The story gives both in about 2 hours, so the story stays the better route.

## Pace targets
Checked by the headless economy run. Hours are total time played by someone who plays both story and battles.

| Moment | Target |
|---|---|
| Third basic skill | 5 minutes |
| Second ultimate | 30 minutes |
| First temple played: second element, its Guardian's ultimate and the second set | About 2 hours |
| Second temple played: third element | About 4.5 hours (needs 15 fights) |
| Third temple played: fourth element | About 7.5 hours (needs 30 fights) |
| Story finished: Harmony aura and title | About 8 hours played in total, of which about 5 are story |
| Every skill and ultimate owned | About 20 hours |

## Daily quests
Three quests a day, 150 Essence each. They are drawn for each player separately when they first join that day (the day changes at 00:00 UTC), one from each of the three groups below, and they are tailored to that player: a quest is only offered if the player owns what it needs, it names a mode the player already plays and an element the player owns, and its size depends on how experienced the player is.

Experience, by fights played: **Newcomer** under 15, **Regular** 15 to 64, **Veteran** 65 or more. Where a quest shows three numbers they are for Newcomer / Regular / Veteran.

**Group 1, play.** Uses the battle mode the player finished most matches in during the last 7 days; a player with none gets Versus PC. One is drawn:

| Quest | Offered only if |
|---|---|
| Play 2 / 3 / 4 matches in that mode | |
| Win 1 / 2 / 3 matches in that mode | |
| Score 3 / 5 / 8 KOs in Brawl | That mode is Brawl |
| Win a round without being knocked out in that mode | That mode is Duel or Teams |

**Group 2, skill.** Uses one element drawn from those the player owns. One is drawn:

| Quest | Offered only if |
|---|---|
| Land 10 / 15 / 25 skills of that element | |
| Cause 10 / 20 / 30 arena reactions | |
| Land a combo of 6 / 8 / 12 hits | |
| Land 1 / 3 / 5 ultimates | |
| Perfect guard 2 / 5 / 8 times | |
| Stop 2 / 4 / 6 attacks with a defensive skill | The player owns a defensive skill |
| Win a match in which both sets landed a skill | The player owns the second set |

**Group 3, next step.** Points at something the player has not done yet. One is drawn from those that apply:

| Quest | Offered only if |
|---|---|
| Clear your next story chapter (Veteran: 2 chapters) | The story is not finished and the next chapter is open |
| Fight a Guardian: start a fight / reach its second phase / reach its third phase | There is a Guardian level the player has not beaten |
| Play a match with a skill or ultimate you bought in the last 7 days in your set | The player bought one in the last 7 days |
| Play one match in a battle mode you have not played in the last 7 days | Always |

Progress counts in every mode unless the quest names one. Sandbox matches in private servers do not count. A quest not finished by the end of the day is replaced, with no penalty. There is no re-roll.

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
