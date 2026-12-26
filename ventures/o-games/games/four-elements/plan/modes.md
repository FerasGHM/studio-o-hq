# Modes

Everything a player can do outside the story: battle modes and Guardian Fights. What each pays in Essence is in progression.md. The story is in story.md.

## Battle modes
A finished match in any of these counts as one fight played.

| Mode | Players | Rules | Ends |
|---|---|---|---|
| Versus PC | 1 | Pick the bot's level 1 to 8 and the arena. Starts at once. A still dummy with a damage readout is also available and counts for nothing | Best of 3 rounds, 99 s each |
| Duel 1v1 | 2 | Random arena | Best of 3 rounds, 99 s each. On time-out the higher share of health wins the round |
| Teams 2v2 and 3v3 | 4 or 6 | A knocked-out player watches until the next round. No friendly fire | Best of 3 rounds, 120 s each; a round ends when one team is out |
| Brawl (free for all) | 12 | A large arena that stays open; players join and leave at any time. Respawn after 3 s with 2 s of protection | Scoring rounds of 8 minutes. KO 2 points, assist 1, ending someone's streak of 3 or more +2. Podium for the top three, then the next round starts. Playing a full round counts as one fight |

- **Free for all size.** Roblox allows up to 200 players in a server. Brawl is 12 because 100 fighters with effects will not hold 30 fps on phones and stops being a fight.

## Guardian Fights
A separate mode. It is not part of the story and needs no story progress. Open from the start.

- **What it is:** one very large Guardian against 1 to 4 players. Each Guardian has three phases and its own way of fighting, built from the same pattern system as the story's temple Guardians (story.md) but with different creatures.
- **Tough by design.** There is no easy level. Challenger is tuned so that an average player alone needs several attempts.
- **Alone or with friends (Feras, 26 Dec).** The fight changes with the number of players. Four players find it easier than one, because the Guardian's health grows more slowly than the team and teammates can revive each other, but it stays hard, because a group faces attacks a solo player never sees. Numbers for Challenger and Champion, tested with the real attacks:

| Players | Health per player | Knock-outs allowed | Extra attacks |
|---|---|---|---|
| 1 | 100% | 3 for the player, no revives | None |
| 2 | 85% | 2 each, plus 2 revives shared | One group attack per phase |
| 3 | 78% | 2 each, plus 3 revives shared | Two group attacks per phase |
| 4 | 75% | 2 each, plus 4 revives shared | Two group attacks per phase, used more often |

  - **Guardian health is set per Guardian**, because extra players help more against some than others (a flying or digging Guardian is hit less often). Health points for 1 / 2 / 3 / 4 players; a player has 120:

| Guardian | Challenger | Champion | Legend |
|---|---|---|---|
| The Ember Fox | 950 / 1,120 / 1,670 / 2,090 | 880 / 1,080 / 1,720 / 1,950 | 820 / 920 / 1,230 / 1,400 |
| The Frost Stag | 870 / 1,110 / 1,720 / 2,210 | 950 / 1,140 / 1,850 / 2,400 | 840 / 850 / 1,180 / 1,420 |
| The Sand Wyrm | 920 / 1,360 / 1,960 / 2,270 | 1,110 / 1,650 / 2,520 / 3,090 | 1,000 / 1,230 / 1,810 / 2,150 |
| The Thunder Roc | 740 / 920 / 1,330 / 1,620 | 620 / 730 / 1,420 / 1,770 | 520 / 560 / 940 / 1,230 |

  With these, bot players win their first Challenger try 9 / 14 / 24 / 30% of the time with 1 / 2 / 3 / 4 players, and their fifth Legend try 6 / 12 / 16 / 19%. So every level gets easier with each friend and stays hard. The source of these numbers is `src/shared/content/Guardians` (stream 10).
  - **Revive:** stand beside a knocked-out teammate for 3 seconds. Being hit interrupts it. The revived player returns with half health. When the shared revives are used up, a knocked-out player watches until the fight ends.
  - **Group attacks:** a sweep that every player must jump; a mark on two players who must move apart before it lands; a charge at whoever is farthest away. Like every Guardian attack they are shown before they land.
  - **At most half of a Guardian's ordinary attacks may threaten every player at once.** With more than that, the help from friends almost disappears.
  - The fight is lost when every player is knocked out at once or the level's time runs out.
  - Rewards are the same for every player in the group and the same as for a solo clear.

| Level | What changes | Opens |
|---|---|---|
| Challenger | The numbers above | From the start |
| Champion | New attacks in every phase, faster telegraphs (never under 0.35 s) | After beating that Guardian at Challenger |
| Legend | Champion's attacks with its own health (table above), the same health per player, 2 knock-outs alone and 1 each in a group, shared revives 0 / 2 / 3 / 4, and a 6-minute limit | After beating that Guardian at Champion |

- **The four Guardians (one per element):**

| Guardian | Arena | How it fights | Rewards for beating it (Challenger / Champion / Legend) |
|---|---|---|---|
| The Ember Fox | A dry meadow that burns | Fast and small for a Guardian. Splits into three foxes, only one real (the real one leaves burning footprints). Sets fires that it then runs through to heal | Ember-paw trail / Ember Fox aura / Foxfire finisher |
| The Frost Stag | A frozen lake | Charges in straight lines that crack the ice; cracked ice breaks under anyone standing on it. Its antlers shield its front, so it must be hit from the side or after a missed charge | Frost-hoof trail / Frost Stag aura / Shatter finisher |
| The Sand Wyrm | Dunes with four stone islands | Travels under the sand and erupts where the sand ripples. Only the stone islands are safe from it, and it swallows one island each phase | Dune trail / Sand Wyrm aura / Sinkhole finisher |
| The Thunder Roc | A mountain top in a storm | Stays in the air. Its lightning marks the ground a second early; struck ground stays charged. It can only be hit when it dives, or when a player is launched or air-comboing next to it | Storm-feather trail / Thunder Roc aura / Thunderclap finisher |

- **Rewards can only be won.** Every Guardian has its own three looks. They are never sold for Robux or Essence. Guardian Fights give no skills, ultimates or anything else that affects a fight.
- Clear times are shown on a board per Guardian and level at the Guardian Gate.

## Arenas
Each battle arena is a 30 by 30 grid of 4-stud cells (Brawl 60 by 60) with a different mix of ground, so the same set plays differently.

| Arena | Ground | Character |
|---|---|---|
| Plaza Ring | The existing balanced mix | Default for Duel |
| Emberhold Terrace | Mostly grass and wood, one pool | Burns fast |
| Tidewatch Pools | Four pools, sand between | Steam and mud everywhere |
| Stonereach Quarry | Stone and sand, little grass | Walls and dust; nothing burns |
| Skyhaven Garden | Grass with two stone lanes and a steady side wind that curves projectiles slightly | Positioning matters |
| The Crossing (Brawl) | Four quarters, one per temple style, with a stone centre | Large |

## Two ways into a battle
Both are at the Battle Gate in the lobby (lobby.md) and both pay the same Essence and count as fights played.

### Quick Match (the game finds the opponents)
- Press the green Play button, which is always on screen in the lobby, or step on the Quick Match pad at the Battle Gate, and choose Duel, 2v2, 3v3 or Brawl. The choice is remembered; a new player starts on Duel.
- The game searches every lobby server for players of similar skill **with the same number of sets**. Friends standing on the pad together go in as one party.
- **Skill number:** a hidden estimate of how good a player is, kept separately for Duel and for Teams and used only by Quick Match. It is never shown, and there is no ranked play, ladder or tier.
- **Search:** starts close to the player's skill number and widens every 5 s. It never mixes set counts in Duel. In Teams, if it has to mix after 10 s, the teams are arranged so both have the same total number of sets. Brawl servers are filled with players of the same set count.
- **Never stuck:** in Duel and Teams, empty places are filled by bots after 20 s, so a match always starts. Bots carry the tag "Trainee" and a bot icon and use the same number of sets as the player. A Brawl server opens at once and bots keep it at 6 fighters or more until players arrive.
- **Newcomers:** a player's first 3 Quick Matches are against Trainees at a gentle level, and matches 4 to 10 prefer other players in their first 10 fights.

### Challenge pads (you fight whoever stands there)
These work like the duel pads in RIVALS: step on one and wait for another player to step on.
- Four pads: Duel (2 places), 2v2 (4 places, two sides), 3v3 (6 places, two sides), Brawl (12 places). Only players in the same lobby server can stand on them.
- There is no matching by skill or by sets. Everyone fights with all the sets they own. While a player stands on a pad, their number of sets shows over their head.
- **When a pad is full** a 5-second countdown runs and the battle starts. Stepping off during the countdown cancels it.
- **When a pad is not full** nothing starts and the players wait; anyone can step off at any time. After 20 seconds of waiting, each player on the pad gets two buttons: "Fill with Trainees", which starts as soon as everyone standing there has pressed it, with bots in the empty places, and "Quick Match", which moves them to Quick Match for that mode. Duel needs both places filled by players or one player and a Trainee; Teams need at least one player on each side; Brawl starts by itself once 4 players stand there and runs a 10-second countdown so others can join.
- Newcomer protection does not apply on pads.

## Rules for both
- **Servers:** Roblox runs and scales all servers. Every match runs in its own reserved server and returns players to their lobby afterwards. Parties stay together.
- **Parties:** up to 3 in Quick Match, 4 in Guardian Fights. In Quick Match a party is matched on its average skill number, raised slightly for each extra member, and on the highest set count in the party.
- **Leavers:** leaving a Duel or Teams match counts as a loss and pays nothing; three in an hour gives a 5-minute queue pause. A bot takes the leaver's seat in Teams.
- **Bots:** the existing `Brain` with 8 levels, using real sets under the same rules as players.
