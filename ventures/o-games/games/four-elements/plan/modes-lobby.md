# Battle modes, matchmaking and lobby

## Battle modes at launch
| Mode | Players | Rules | Ends |
|---|---|---|---|
| Training (1 v PC) | 1 | Pick the bot's level 1 to 8 and the arena. A still dummy with a damage readout is also available. Starts at once | Best of 3 rounds, 99 s each |
| Duel 1v1, casual | 2 | Set parity (fight.md). Random arena | Best of 3 rounds, 99 s each. On time-out the higher health share wins the round |
| Duel 1v1, ranked | 2 | Same, with rating. Opens after 20 fights played | Same |
| Teams 2v2 | 4 | A knocked-out player watches until the next round. No friendly fire | Best of 3 rounds, 120 s each; a round ends when one team is out |
| Teams 3v3 | 6 | Same | Same |
| Brawl (free for all) | 12 | A large arena that stays open; players join and leave at any time. Respawn after 3 s with 2 s of protection. Health refills slowly out of combat | Scoring rounds of 8 minutes; KO = 2 points, assist = 1, ending someone's streak of 3 or more = +2. Podium for the top three, then the next round starts |
| Crown of Elements (special mode) | 8 to 12 | One player holds the Crown: four fixed sets, the same for every holder, covering all four elements; 150% health; a beam of light marks them. Everyone else has strikes, guard and dash only. The player who lands the last hit on the holder takes the Crown. The first holder is whoever reaches the Crown in the centre first | 3 minutes. One point per second held. Most points wins |
| Guardian Fights | 1 to 4 | See story.md | Per fight |

- **4v4 and 5v5** use the Teams rules. They are playable in private servers from launch and become public queues by a config flag when the median wait in 3v3 is under 20 s at peak.
- **Free for all size.** Roblox allows up to 200 players in a server. Brawl starts at 12 because 100 fighters with effects will not hold 30 fps on phones and stops being a fight. The size is a config value; it is raised in steps (16, 20) only after bot load tests hold the frame budget. Elemental Storm, a 30 to 50 player event on a shrinking arena, comes later if those tests pass.
- **Hidden Elements (later):** hide and seek using the reactions. Hiders become a flame, a puddle, a rock or a breeze; seekers reveal them with the opposite element.

## Arenas at launch
Each is a 30 by 30 grid of 4-stud cells (Brawl 60 by 60) with a different mix of ground, so the same set plays differently.
| Arena | Ground | Character |
|---|---|---|
| Plaza Ring | The existing balanced mix | Default for Duel |
| Emberhold Terrace | Mostly grass and wood, one pool | Burns fast; fire and air shine, water and earth control |
| Tidewatch Pools | Four pools, sand between | Steam and mud everywhere |
| Stonereach Quarry | Stone and sand, little grass | Walls and dust; nothing burns |
| Skyhaven Garden | Grass with two stone lanes and a steady side wind that curves projectiles slightly | Positioning matters |
| The Crossing (Brawl, Crown) | Four quarters, one per temple style, with a stone centre | Large |

## Matchmaking
- **Servers:** Roblox runs and scales all servers. The lobby is one place with 30 players per server; every match runs in its own reserved server in the Match place and returns players to a lobby afterwards. Parties stay together.
- **Queues:** one queue per mode, held in MemoryStore so it spans all lobby servers. A queue entry carries rating, party size and set count.
- **Rating:** Glicko-2, separate for Duel and for Teams. Casual and ranked share nothing. Brawl and Crown are unrated.
- **Search:** starts at ±75 rating and widens by 50 every 5 s.
- **Bots fill:** in casual Duel and Teams, empty seats are filled by bots after 20 s so a match always starts. Bots are shown with the tag "Trainee" and a bot icon. Ranked never uses bots; after 60 s it offers a casual match.
- **Newcomers:** a player's first 3 public matches are against Trainees at a gentle level, and matches 4 to 10 prefer other players in their first 10 fights.
- **Parties:** up to 3 in public queues (5 in private servers). A party's rating is its average plus 30 per extra member.
- **Leavers:** leaving a Duel or Teams match counts as a loss and pays nothing; three in an hour gives a 5-minute queue pause. A bot takes the leaver's seat in Teams.
- **Bots:** the existing `Brain` with 8 levels, using real sets that follow the same rules as players.

## Lobby
A round plaza about 200 studs across with the four temples on its edge: Emberhold north, Skyhaven east, Tidewatch south, Stonereach west. 30 players per server. First-time players arrive after the prologue; everyone else spawns at the centre.

### Plaza stations
| Station | Where | What it does |
|---|---|---|
| The Great Bell | Centre | Spawn point. Rings, with the player's name shown, when someone in the server finishes the story |
| Battle Gate | North-east | Six pads: Duel, Ranked, 2v2, 3v3, Brawl, Crown. Standing on a pad queues the player; friends on the same pad queue as a party. A sign over each pad shows the current wait |
| Story Gate | South-west | Opens the chapter map; shows the next act's gate as a progress bar |
| Guardian Gate | Beside the Story Gate | Guardian Fights: this week's twist, the newest Guardian, the weekly board |
| Set Table | Beside the Bell | Build and name sets; preview each skill on a small dummy |
| Market | South-east | The shop. A pedestal shows this week's Temple Drop with its countdown; a second shows the rotating shelf |
| Mirror | In the Market | Try on any cosmetic, owned or not |
| Quest Board | Beside the Bell | Daily and weekly quests, first-win bonus |
| Season Path | A walkway from the Bell to the Market | The 40 season-pass tiers as lanterns that light as they are reached |
| Hall of Legends | North-west | Statues of the ten highest-rated Duel players, updated hourly, wearing their own avatars and auras |
| Sparring Ring | West | Step in to fight anyone else in the ring. No rewards, no rating |
| VIP Terrace | Raised, east | VIP chest for the monthly drop, a second sparring ring, a second Mirror |
| Portal to private servers | Beside the Battle Gate | Create or join a private server; owners with Private Server Plus get the control panel there |

### Inside each temple
| Station | What it does |
|---|---|
| Altar of Skills | Buy that element's skills and ultimates with Essence; buy the element itself if not owned |
| Trial Dummy | Try any skill or ultimate of that element before buying it |
| Mastery Hall | Shows the player's mastery level for that element, the next reward, and the wall of Masters |
| Mentor | Standing by the door; gives that element's tips and, for home-element players, the next story chapter |
| Guardian's Roost | Dark and still until the player wakes that Guardian in the story, then alive with the Guardian resting there |
| Theme Stall | That element's effect themes for sale |

### Menu
Everything above is also in a menu reachable from anywhere in the lobby: Play (with a Quick Play button that repeats the last mode), Sets, Skills, Story, Shop, Quests, Season, Profile (titles, mastery, rank, stats), Settings (controls layout, effects quality, reduce flashes, show standard effects on opponents, sound). Walking to stations is optional.
