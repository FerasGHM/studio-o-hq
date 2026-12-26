# Modes

Everything a player can do outside the story: battle modes, Guardian Fights and events. What each pays in Essence is in progression.md. The story is in story.md.

## Battle modes
A finished match in any of these counts as one fight played.

| Mode | Players | Rules | Ends |
|---|---|---|---|
| Versus PC | 1 | Pick the bot's level 1 to 8 and the arena. Starts at once. A still dummy with a damage readout is also available and counts for nothing | Best of 3 rounds, 99 s each |
| Duel 1v1 | 2 | Set parity (fight.md). Random arena | Best of 3 rounds, 99 s each. On time-out the higher share of health wins the round |
| Teams 2v2 and 3v3 | 4 or 6 | A knocked-out player watches until the next round. No friendly fire | Best of 3 rounds, 120 s each; a round ends when one team is out |
| Brawl (free for all) | 12 | A large arena that stays open; players join and leave at any time. Respawn after 3 s with 2 s of protection | Scoring rounds of 8 minutes. KO 2 points, assist 1, ending someone's streak of 3 or more +2. Podium for the top three, then the next round starts. Playing a full round counts as one fight |
| Crown of Elements | 8 to 12 | One player holds the Crown: four fixed sets, the same for every holder, covering all four elements; 150% health; a beam of light marks them. Everyone else has strikes, guard and dash only. Whoever lands the last hit on the holder takes the Crown. The first holder is whoever reaches the Crown in the centre first | 3 minutes. One point per second held. Most points wins |

- **4v4 and 5v5** use the Teams rules. They are playable in private servers from launch and become public queues by a config flag when the median wait for 3v3 is under 20 s at peak.
- **Free for all size.** Roblox allows up to 200 players in a server. Brawl starts at 12 because 100 fighters with effects will not hold 30 fps on phones and stops being a fight. The size is a config value, raised in steps (16, 20) only after bot load tests hold the frame budget.

## Guardian Fights
A separate, permanent mode. It is not part of the story and needs no story progress. Open from day one.

- **What it is:** one very large Guardian against 1 to 4 players. Each Guardian has three phases and its own way of fighting, built from the same pattern system as the story's temple Guardians (story.md) but with different creatures.
- **Tough by design.** There is no easy level. Challenger is tuned so that an average player alone needs several attempts.
- **Alone or with friends (Feras, 26 Dec).** The fight changes with the number of players. Four players find it easier than one, because the Guardian's health grows more slowly than the team and teammates can revive each other, but it stays hard, because a group faces attacks a solo player never sees. Starting numbers, to be tuned by testing:

| Players | Guardian health | Health per player | Knock-outs allowed | Extra attacks |
|---|---|---|---|---|
| 1 | 100% | 100% | 3 for the player | None |
| 2 | 170% | 85% | 2 each, plus 2 revives shared | One group attack per phase |
| 3 | 235% | 78% | 2 each, plus 3 revives shared | Two group attacks per phase |
| 4 | 300% | 75% | 2 each, plus 4 revives shared | Two group attacks per phase, used more often |

  - **Revive:** stand beside a knocked-out teammate for 3 seconds. Being hit interrupts it. When the shared revives are used up, a knocked-out player watches until the fight ends.
  - **Group attacks:** a sweep that every player must jump; a mark on two players who must move apart before it lands; a charge at whoever is farthest away. Like every Guardian attack they are shown before they land.
  - The fight is lost when every player is knocked out at once or the level's time runs out.
  - Rewards are the same for every player in the group and the same as for a solo clear.

| Level | What changes | Opens |
|---|---|---|
| Challenger | The numbers above | Day one |
| Champion | New attacks in every phase, faster telegraphs (never under 0.35 s) | After beating that Guardian at Challenger |
| Legend | Champion rules with one knock-out fewer per player, half the shared revives, and a 6-minute limit | After beating that Guardian at Champion |

- **Launch roster (four, one per element):**

| Guardian | Arena | How it fights | Rewards for beating it (Challenger / Champion / Legend) |
|---|---|---|---|
| The Ember Fox | A dry meadow that burns | Fast and small for a Guardian. Splits into three foxes, only one real (the real one leaves burning footprints). Sets fires that it then runs through to heal | Fox-tail sash / Ember Fox aura / Foxfire finisher |
| The Frost Stag | A frozen lake | Charges in straight lines that crack the ice; cracked ice breaks under anyone standing on it. Its antlers shield its front, so it must be hit from the side or after a missed charge | Antler sash / Frost Stag aura / Shatter finisher |
| The Sand Wyrm | Dunes with four stone islands | Travels under the sand and erupts where the sand ripples. Only the stone islands are safe from it, and it swallows one island each phase | Dune sash / Sand Wyrm aura / Sinkhole finisher |
| The Thunder Roc | A mountain top in a storm | Stays in the air. Its lightning marks the ground a second early; struck ground stays charged. It can only be hit when it dives, or when a player is launched or air-comboing next to it | Feather sash / Thunder Roc aura / Thunderclap finisher |

- **Rewards can only be won.** Every Guardian has its own three looks. They are never sold for Robux or Essence. Guardian Fights give no skills, ultimates or anything else that affects a fight.
- **New Guardians** join the roster permanently about every 6 weeks, each with its own three looks.
- Clear times are shown on a board per Guardian and level at the Guardian Gate.

## Events
Limited-time happenings on the Event Ground, an open field at the edge of the lobby that is empty the rest of the time (lobby.md). One event about every 6 weeks, each lasting 10 days. Two kinds, alternating:

| Kind | What happens | Reward |
|---|---|---|
| Special Guardian | A Guardian that exists only for the event appears on the Event Ground. Everyone in the lobby can see it and walk in to fight it, solo or in groups, under Challenger rules. It does not join the permanent roster. First planned: the Lantern Dragon | Its own look (sash, aura or finisher), earned by beating it, never sold and never available again |
| Festival | The Event Ground becomes a fairground for a seasonal theme (New Year lanterns, spring bloom, summer storm, harvest moon) with one themed twist on Brawl, for example lantern-lit night fights | One themed look earned by playing 10 matches during the festival |

Themed items that are sold during an event are in shop.md.

## Arenas at launch
Each battle arena is a 30 by 30 grid of 4-stud cells (Brawl and Crown 60 by 60) with a different mix of ground, so the same set plays differently.

| Arena | Ground | Character |
|---|---|---|
| Plaza Ring | The existing balanced mix | Default for Duel |
| Emberhold Terrace | Mostly grass and wood, one pool | Burns fast |
| Tidewatch Pools | Four pools, sand between | Steam and mud everywhere |
| Stonereach Quarry | Stone and sand, little grass | Walls and dust; nothing burns |
| Skyhaven Garden | Grass with two stone lanes and a steady side wind that curves projectiles slightly | Positioning matters |
| The Crossing (Brawl, Crown) | Four quarters, one per temple style, with a stone centre | Large |

## Matchmaking
- **Servers:** Roblox runs and scales all servers. Every match runs in its own reserved server and returns players to a lobby afterwards. Parties stay together.
- **Queues:** one per mode, shared across all lobby servers. A queue entry carries the player's skill number, party size and set count.
- **Skill number:** a hidden estimate of how good a player is, kept separately for Duel and for Teams and used only to find fair opponents. It is never shown, and there is no ranked play, ladder or tier.
- **Search:** starts close to the player's skill number and widens every 5 s.
- **Same number of sets:** Duel always uses parity (fight.md). Teams looks first for players with the same set count; if after 10 s it has to mix, the teams are arranged so both have the same total number of sets. Brawl and Crown servers are filled by set count, one-set players together, while enough are online. In Crown it matters least, because only the Crown holder has skills and the Crown's kit is fixed.
- **Bots fill:** in Duel and Teams, empty seats are filled by bots after 20 s so a match always starts. Bots carry the tag "Trainee" and a bot icon.
- **Newcomers:** a player's first 3 public matches are against Trainees at a gentle level, and matches 4 to 10 prefer other players in their first 10 fights.
- **Parties:** up to 3 in public queues, 5 in private servers, 4 in Guardian Fights. A party is matched on its average skill number, raised slightly for each extra member.
- **Leavers:** leaving a Duel or Teams match counts as a loss and pays nothing; three in an hour gives a 5-minute queue pause. A bot takes the leaver's seat in Teams.
- **Bots:** the existing `Brain` with 8 levels, using real sets under the same rules as players.

## Later
Hidden Elements: hide and seek using the reactions. Hiders become a flame, a puddle, a rock or a breeze; seekers reveal them with the opposite element. Elemental Storm: a 30 to 50 player event on a shrinking arena, if load tests pass.
