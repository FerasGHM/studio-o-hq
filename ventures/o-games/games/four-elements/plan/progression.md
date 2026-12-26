# Progression

Replaces the level table in `src/shared/Progress.luau`. Old saves migrate: everything a player already owns stays owned, each owned element becomes one set, and levels convert to Essence at 300 per level.

## First five minutes
1. A new player lands in the Choice Room, not the lobby. Four fighters each loop a 6-second demonstration of one element. Walk to one and you can try its strikes and three basic skills on a dummy. No timer.
2. Confirm the element. Pick 2 of its 3 basic skills (each shown as a 3-second clip with its job in one line). Pick 1 of its 2 basic ultimates the same way.
3. Prologue: the guided first fight against the gentle bot (existing `Lesson`, six steps), ending on the ultimate.
4. Reward screen pays 150 Essence. The mentor walks the player to the Altar of Skills in their temple, where the third basic skill costs exactly 150.
5. The lobby opens. Quick Play is highlighted.
Target: first hit landed within 60 seconds of joining, lobby reached within 5 minutes.

## Essence (the one earned currency)
### Earning
| Source | Essence |
|---|---|
| Duel or Teams match, loss | 60 |
| Duel or Teams match, win | 120 |
| Performance bonuses per match, 10 each, up to 40 | 5 or more arena reactions; 2 or more perfect guards or defensive skills that worked; a combo of 8 or more hits; 3 or more different skills landed |
| Versus PC (Training), any result | 60% of the above |
| Brawl and Crown | 25 per minute played plus 15 per KO or per 10 seconds holding the Crown, at most 160 per match |
| First win of the day | +200 |
| Daily quests (3 a day) | 150 each |
| Weekly quests (3 a week) | 600 each |
| Playing in a party with a friend | +10% on match earnings |
| VIP | +20% on match earnings |
| Story chapter, first clear | 500 (Guardian chapters 1,000, last chapter 2,000) |
| Story chapter, replay | 50 |
| Guardian Fights, first clear of the weekly twist | 600 |
| Free track of the season pass | 6,000 across the season |
Target: about 2,000 an hour for an active player. Leaving a match early pays nothing. A player who does not move for 30 s is removed.

### Spending
| Item | Essence |
|---|---|
| Third basic skill of the home element | 150 |
| Second basic ultimate of the home element | 400 |
| An element (comes with its strikes and 2 basic skills of the player's choice, no ultimate) | 3,000 for the second, 9,000 for the third, 18,000 for the fourth. The first extra element is free through Story Act 1 |
| Third basic skill of a later element | 500 |
| Each basic ultimate of a later element | 1,500 |
| Advanced skills (16 in total), priced by how many the player already owns | 600, 900, 1,200, 1,600, 2,000, then 2,500 each |
| A Guardian ultimate without beating that Guardian | 6,000 (free by beating the Guardian) |
Essence never buys set slots, mastery, rank, titles or cosmetics. Cosmetics are bought with Robux or earned.

### Pace targets (checked by the headless economy run, then live data)
| Moment | Target time played |
|---|---|
| Third basic skill | 5 minutes |
| Second ultimate | 30 minutes |
| Second set and second element | 1 to 2 hours (Story Act 1), or about 2 hours of battles |
| Third element | about 7 hours |
| Fourth element | about 15 hours |
| Every skill and ultimate | about 35 to 40 hours |
After that, the reasons to play are mastery, rank, seasons, Guardian Fights and limited drops.

## Set slots (earned only, never bought)
| Slot | Through the story | Through battles |
|---|---|---|
| 2 | Finish Act I | 25 fights played |
| 3 | Finish Act III | 100 fights played |
| 4 | Finish Act IV | 250 fights played |
Whichever comes first. Fights against the PC count.

## Mastery (per element, earned only by using it)
10 mastery points for each fight in which the element's skills were used, plus 1 for each of its skills that landed. Looks and names only.
| Level | Points | Reward |
|---|---|---|
| 2 | 100 | Element badge on the player card |
| 3 | 300 | Aura stage 1: glow on the hands while attuned |
| 5 | 1,000 | Second colour for that element's effects, switchable: Fire gold, Water teal, Earth jade, Air violet |
| 7 | 2,500 | Aura stage 2: full-body aura while attuned |
| 9 | 5,000 | Entrance: a 2-second element flourish when a match starts |
| 10 | 8,000 (about 30 hours with that element) | Title "Master of Fire" (or Water, Earth, Air); master colour: Fire white-blue, Water glowing indigo, Earth obsidian with gold veins, Air storm-grey with flickers; the player's name on that temple's Mastery Hall wall |
Mastery colours are never sold, so they always mean time spent.

## Titles from how you play
Recalculated after every match from the player's last 50 fights. A title is earned when the player is in the top 15% of all players on that measure. The player chooses one earned title to show over their head and on result screens.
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

## Rank (Duel 1v1 only at launch)
- Opens after 20 fights played. Rating is Glicko-2, shown as tiers: Initiate, Adept, Warden, Sage, Master, each with three divisions, then Legend (top 500 by rating).
- Seasons last 8 weeks. At season end ratings move halfway back toward the middle.
- Season-end rewards: a name plate in the colour of the highest tier reached; Legend players get that season's Legend aura.

## Quests
Three daily quests are drawn at 00:00 UTC from this pool, never two of the same kind: win 2 matches; play 3 matches in any mode; land 15 skills of one named element; cause 20 arena reactions; perfect guard 5 times; land 3 ultimates; play 1 Teams match; play 1 story chapter or Guardian Fight; win a match using two sets; score 5 KOs in Brawl.
Three weekly quests are drawn on Monday: win 15 matches; play 5 matches in each of two named modes; earn 3 stars in any 3 story chapters; reach a 12-hit combo; hold the Crown for 120 seconds in total; play 10 matches in a party.
One daily quest can be re-rolled each day for free.
