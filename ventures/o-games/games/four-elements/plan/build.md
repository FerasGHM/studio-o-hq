# Animation, technical design and build order

## Animation and feel
Done in-house (Feras, 26 Dec). A paid animator is brought to Feras as a costed request only if both in-house ways below fail the Auditor.

### What the reference does that we do not yet
From a frame-by-frame look at The Strongest Battlegrounds' December 2026 update showcase (three sequences) against our 25 Dec capture. Our effects and camera cuts are comparable in scale. The gaps:
1. **Bodies.** Their poses are hand-keyed and extreme: twists through hips and shoulders, deep crouches, recovery poses held for a second or more. Ours are code-posed and stiffer, with arms that stay near a T.
2. **Impact hold.** Their big hit freezes on the contact pose (about 0.9 s on a counter) and then releases with a burst that fills the screen. Ordinary hits flash a white star burst.
3. **Victims.** Theirs ragdoll, bounce and get slammed again, and rubble stays on the ground.
4. **Inserts.** Extreme close-ups of faces, full-screen colour frames, and a world that darkens and tints while a move plays.
They also show red splashes on some hits. We do not copy that.

### The benchmark: one skill and one ultimate first
Feras (26 Dec), after playing the current build: some skill animations are nice, some are bad, and overall they can be more epic. So no other move is animated until two moves reach the level of The Strongest Battlegrounds.
- **The two moves are Air's:** Gust Palm (skill) and Tempest (ultimate). Feras (26 Dec): all the Air animations are bad, Fire and Earth are sort of nice, and all of them need work. The benchmark is set on the weakest element.
- **No existing move is kept as it is.** Once the benchmark has passed, every skill, ultimate and strike in all four elements is reworked to it.
  - **Air:** redone from scratch. Wind is invisible, so it is shown through what it moves: dust and debris pulled along, the air bending the picture behind it, thin slicing arcs, cloth and grass whipping, fighters lifted and thrown.
  - **Fire, Earth and Water:** the idea of each move may stay, but its body movement, impact, victim reaction, arena damage and close-ups are rebuilt to the benchmark.
- **Each is made two ways, both in-house:**
  - **A, code poses rebuilt on animation principles:** anticipation before every hit, overshoot and settle after, key poses held, the whole body turning from the hips, eased timing in place of even timing, a distinct silhouette per move.
  - **B, Studio's video-to-animation** (`generate_animation_from_video`) from reference clips of real martial-arts movements, cleaned up and retimed in code.
- **Each must close all five gaps:** body movement, the impact freeze, how the victim reacts (ragdoll, bounce, slam), lasting arena damage (rubble, scorch, cracks that stay), and close-ups.
- **The gate:** the Auditor sees A, B and the reference clip side by side without labels and scores pose strength, weight, impact and readability. Work continues on the two moves until one way matches the reference. Feras then sees the two finished moves next to the reference.
- **After the gate:** the winning way becomes the pipeline, and the two moves become the bar. Every other move has to match them: all 20 skills, 16 strikes, 12 ultimates, movement, guard, hit reactions and KO. The moves that already exist are redone to the bar, not kept as they are.
- If neither way reaches the bar, the animator request goes to Feras with samples and a cost.

### Feel features (code, built regardless of the test)
| Feature | Numbers |
|---|---|
| Hit stop | Strike 0.05 s; skill 0.10 s; guard-break or slam 0.14 s; ultimate first contact 0.5 to 0.9 s with a slow push-in of the camera |
| Hit flash | A white burst at the contact point for 2 frames on every hit; a full-screen white frame only on ultimates |
| Camera shake | Scaled to damage; none for the player being comboed, so they can still read the fight |
| Victim reactions | Light flinch; heavy stagger; launch; ragdoll on knockdown with one bounce; get-up roll |
| Ground marks | Cracks and rubble where a slam or heavy skill lands, lasting 8 s, at most 40 pieces per arena |
| World grading | During an ultimate the world darkens 40% and takes a tint of that element |
| Inserts | 0.4 s face close-up when an ultimate starts (existing `Face`), name card for the ultimate |
| Sound | Every windup, contact and release has its own sound; contact sounds duck the music for 0.2 s |
| Reduce flashes setting | Removes white frames and halves shake, for comfort and photosensitivity |
| Quality tiers | Existing `Quality`: three tiers picked from measured frame time; the lowest halves particle counts and drops rubble |

## Technical design
### Places and code
- One experience, three places: **Lobby** (with the Event Ground), **Match** (all battle modes), **Story** (chapters and Guardian Fights, which share the Guardian pattern system).
- One repository. Shared code is built into every place with Rojo; third-party packages through Wally.
- Folders: `shared/rules` (pure fight rules, moves, arena, progress, economy; no Roblox APIs), `shared/content` (data tables: skills, prices, quests, cosmetics, chapters, Guardian patterns, modes, arenas, strings), `server/*` and `client/*` per place, `tests`.

### Authority and fairness
- The server decides every hit, reward and purchase. Clients send inputs only and predict their own moves (existing `Guess`).
- Every remote call is checked for type, range and rate. Inputs that are impossible (cooldown, energy, distance) are dropped and counted; repeated offenders are removed from the match.
- Hits against other players are judged against where the target was when the attacker pressed, up to 150 ms back.

### Player data
- One profile per player in a DataStore, loaded with session locking (ProfileStore) so two servers never write the same player.
- Schema version 3: owned elements, skills, ultimates; sets (2: three skill ids, ultimate id, lead element, name); Essence; fights played; story progress; Guardian Fight clears per Guardian and level; cosmetics owned and equipped; passes; today's quests and their progress; hidden skill number per mode family; settings. Migrations from v2 are written and tested.
- Purchases: every Robux product is granted inside `ProcessReceipt`, recorded by purchase id, and safe to run twice.
- Leaderboards (Guardian Fight clear times) in ordered DataStores, refreshed at most once a minute per server.

### Content as data and live tuning
- Nothing a designer would change is in code: move numbers, prices, payouts, gates, quest pools, the shop list, mode sizes and timers, bot levels, chapter scripts, Guardian patterns.
- A live config, read by every server every 60 s, holds feature flags (each mode on or off) and balance overrides, so these change without publishing a new version.
- Releases go to a staging copy of the experience first, then to production with Roblox's server restart for updates.

### Scale
- Every server is small and independent: 30 in a lobby, 2 to 12 in a match, 1 to 4 in a story chapter. A million players at once is about 60,000 servers that Roblox starts and stops; nothing in our design is a single shared point except queues and leaderboards.
- Queues are split by mode and skill band so no single MemoryStore structure grows with the whole player base. All DataStore and MemoryStore use is budgeted per player per minute and stays under Roblox's per-server limits; the budget is a test.
- Each match server is held to a frame budget: server step under 8 ms with 12 fighters, client 30 fps on the lowest tier in the heaviest moment (twelve fighters, three ultimates, a burning arena). Bot load tests run this for every mode before every release.

### Measurement
Events sent to Roblox analytics: funnel (joined, element chosen, prologue finished, first purchase at the Altar, first public match, day-1 and day-7 return); every match (mode, length, result, sets used, set count, skill number); pick and win rate per skill and ultimate; Essence earned by source and spent by item; story chapter starts, clears, fails and time; shop views and purchases; frame time and ping by device class. 

### Text and safety
- Every string is in one table for Roblox's automatic translation. No player-written text is ever shown: set names come from a list of words.
- Chat is Roblox's own, with its age rules. No links out of Roblox.

## All ages
- Target rating: Mild, the rating Roblox's search lists for The Strongest Battlegrounds, RIVALS and Forsaken. The questionnaire answers: repeated mild violence, no blood, no fear content, no gambling, no paid random items.
- Mild can reach ages 5 and up. A new game is first shown only to age-checked players of 16 and over. It opens to younger players after 100 plays from highly engaged players within 60 days and a safety review, and the owner needs ID verification, 2FA and either a refundable fee or two months of Roblox Plus. So the launch has to win teenagers and adults first.
- Things Feras does himself when the time comes: ID verification, 2FA, the fee or subscription, the maturity questionnaire, turning on public access.

## Build order and work split
Feras gave the go-ahead to build on 26 Dec, in parallel, with a clear split. Agents on a lower model build this. This thread keeps the plan; it does not build.

### Rules for every stream
- A stream changes only the folders listed for it. Anything it needs changed elsewhere goes to that folder's owner as a request.
- The shared interfaces (`src/shared/api`) and the Rojo project files belong to the foundation and then to the integration owner. A stream that needs an interface changed asks; it does not edit.
- Every stream works on its own git branch from the foundation branch, ships headless tests (Lune) with its work, and builds its place file in the cloud with Rojo. Nothing is merged with failing tests.
- Numbers come from the plan pages and `sim/final.rules`. A stream that thinks a number is wrong reports it; it does not change it.
- Maps and stations are written as code or Rojo model files, never placed by hand in Studio, so they merge in git.

### Folder layout the foundation creates
| Folder | Holds |
|---|---|
| `src/shared/api` | The written interfaces: rules API, data API, the list of remote calls, UI events, the data handed over when players move between places |
| `src/shared/rules` | Pure fight rules: Fight, Moves, Arena, Guess, Brain. No Roblox APIs |
| `src/shared/economy` | Pure pay, prices, gates and quest rules |
| `src/shared/content` | Data tables, one file or folder per owner: `Skills`, `Pay`, `Prices`, `Quests`, `Modes`, `Arenas`, `Shop`, `Looks`, `Chapters/<temple>`, `Guardians/<name>`, `Strings/<stream>` |
| `src/server/common` | Player data, receipts, live config, analytics, input checks |
| `src/server/lobby`, `src/server/match`, `src/server/story` | Server code per place |
| `src/client/common` | Input, screen controls, shared UI parts, quality tiers |
| `src/client/fx` | Animation, effects, camera, sound |
| `src/client/lobby`, `src/client/match`, `src/client/story`, `src/client/looks` | Client code per place, and the sold looks |
| `places/lobby`, `places/match`, `places/story` | Maps and place project files |
| `tests/<stream>` | Each stream's headless tests |

### Stage 0: foundation (one agent, already started in its own thread)
Splits the current game into the layout above without changing how it plays; schema v3 with migration from v2; the content tables as empty typed shells; the interfaces in `src/shared/api`; the three place project files; CI that runs syntax and every `tests/` folder on each push. Done when the current game still passes its tests in the new layout and every stream below has a folder, an interface and a passing empty test.

### Stage 1: ten streams at the same time
"Needs" is what must exist before a stream can start. Everything else it gets from the interfaces.

| Stream | Builds | Only it may change | Needs | Done when | Studio |
|---|---|---|---|---|---|
| **1. Fight rules** | Two sets and mid-fight switching, strikes following the last skill, the 20 skills and 12 ultimates with the tested numbers, the three new defensive skills, combo rules counted per victim, perfect guard 0.8 s, the turn-order fix, team and many-fighter rules, bots that use sets | `src/shared/rules`, `src/shared/content/Skills`, `tests/rules` | Foundation | Its headless run reproduces `sim/RESULTS.md` within 3 points; the infinite search finds nothing over 6.5 s or half a health bar; the turn-order test shows 50% for even fights | None |
| **2. Economy and save** | Pay, prices, the 15 and 30 fight gates, refunds, the same-person pay rule, daily quests picked per player, player data and migration | `src/shared/economy`, `src/shared/content/Pay`, `Prices`, `Quests`, `src/server/common/Data`, `tests/economy` | Foundation | Economy run hits the pace table within 15%; no quest is ever offered that the player cannot do (checked over 10,000 generated players); old saves migrate | None |
| **3. Platform** | Live config, analytics events, checks on every remote call, staging copy, the bot load-test tool | `src/server/common` except `Data` and `Receipts`, `tests/platform` | Foundation | A bot run fills the funnel and balance tables; an impossible input is dropped and counted; a config change reaches a running server in 60 s | None |
| **4. Match** | The Match place: Duel, Teams, Brawl, Versus PC, round flow, results and pay-out calls, set tabs and the fight screen (three bars in the first fight), target lock, the six arenas | `src/server/match`, `src/client/match`, `src/client/common`, `places/match`, `src/shared/content/Modes`, `Arenas`, `tests/match` | Foundation. Uses the existing fight rules until stream 1 lands, then switches | A full match of every mode runs with bots in the cloud build; in Studio, 12 fighters in Brawl hold 30 fps on the lowest tier | Yes, second in line |
| **5. Matchmaking** | Quick Match queues across servers by skill and number of sets, bots filling after 20 s, the challenge pads' logic, parties, newcomer matches, leavers, moving players between places | `src/server/lobby/queue`, `tests/queue` | Foundation | In a simulated population a match always starts within 25 s; Duel never mixes set counts; a pad that is full starts in 5 s and on one that is not only the first who came can press START NOW | None until integration |
| **6. Lobby** | The plaza and its seven stations, the four temples and their three stations, the empty Event Ground, the Play button, the menu, the Choice Room and the first five minutes | `src/server/lobby` except `queue`, `src/client/lobby`, `places/lobby`, `tests/lobby` | Foundation | Everything reachable in 3 taps from the menu; a new player reaches the lobby in under 5 minutes in a bot walk-through; in Studio, 30 players at 30 fps on the lowest tier | Yes, third in line |
| **7. Shop and looks** | Receipts, VIP, Essence packs, the boost, the limited items with purchase numbers, the Market screens and try-on, and the looks themselves: effect themes, finishers, win poses, emotes, trails | `src/server/common/Receipts`, `src/shared/content/Shop`, `Looks`, `src/client/looks`, `tests/shop` | Foundation for the commerce. The looks wait for the animation benchmark to pass, so they are built to the same bar | Every product grants exactly once under repeated and interrupted receipts; every look can be tried on and worn; themes change no shape, size or timing (checked by test) | Yes, late, short |
| **8. Animation and feel** | The benchmark (Gust Palm and Tempest), then every strike, skill and ultimate reworked to it, movement, guard, hit reactions, KO, and the feel features | `src/client/fx`, `media` | Nothing; it works on the current build and is already running in "Build four-element Roblox fighting game" | The Auditor's blind side-by-side against the reference for the benchmark, then against the benchmark for every other move | Yes, first in line and the main user throughout |
| **9. Story** | First one agent: the chapter framework, the five chapter kinds, the enemy kit, the Guardian pattern system, and the chapters around the temples (prologue, two Ash duels, two-part finale). Then four agents at once, one per temple, 9 chapters each | Framework agent: `src/server/story`, `src/client/story`, `places/story/common`, `tests/story`. Temple agents: `src/shared/content/Chapters/<temple>` and `places/story/<temple>` only | Foundation. Temple agents need the framework and one finished sample chapter | Bot players at three skill levels finish every chapter; each temple measures about 1.5 hours; each temple Guardian takes an average bot several attempts | Yes, fourth in line, one temple at a time |
| **10. Guardian Fights** | The four Guardians at three levels with the tested scaling for 1 to 4 players, revives, group attacks, clear-time boards, their rewards | `src/shared/content/Guardians`, `src/server/story/guardians`, `places/story/guardians`, `tests/guardians` | The Guardian pattern system from stream 9's framework agent. Until then it builds the scaling and revive rules headlessly | Bot players clear Challenger in under 10% of first attempts and over 60% by the tenth; group clear rates match `sim/RESULTS.md` within 5 points; four players at 30 fps on the lowest tier | Yes, after the first temple |

### One owner for putting it together and testing: the integration owner
One agent, in its own thread, from the day the foundation lands. It builds no features.
- Owns `src/shared/api`, the Rojo project files, CI and the main build branch after the foundation hands them over. It is the only one who merges stream branches and the only one who changes an interface.
- Every day: merges what passes, builds the three places in the cloud, runs every stream's tests together and a bot play-through from the Choice Room to a finished match. What breaks goes back to the stream that owns the folder.
- Keeps the Studio queue (below) and runs the combined build in Studio.
- Brings each finished piece to the Auditor, who judges it with a clean context against the plan and the reference.
- Updating Feras's private game is done only with File > Publish As > Overwrite, never plain Publish, and saving into his Roblox account needs his own typed words or his own clicks.

### Roblox Studio: one Mac, one session at a time
Studio runs only on Feras's Mac, so Studio time is the scarce thing. Rules:
- Streams 1, 2, 3 and 5 never need it. Everything that can be proved with numbers is proved headlessly in the cloud.
- A stream asks the integration owner for a slot only for what cannot be judged headlessly: how it looks, how it feels, and frame rate in the phone emulator. It arrives with a built place file and a written checklist, and leaves when the checklist is done.
- Order of first slots: (1) Animation, for the Gust Palm and Tempest benchmark, which also holds Studio whenever nobody else has a slot; (2) Match, as soon as a two-set fight runs; (3) Lobby; (4) Story, the sample chapter and then one temple at a time; (5) Guardian Fights; (6) Shop and looks; (7) the integration owner's combined build, which then takes a slot every day.
- The Mac has to be awake with Studio open and signed in. When it is not, Studio work waits and headless work carries on.

### Stage 2: the gate
The integration owner's combined build passes every test; the Auditor's blind check passes; a private test with real players (Feras, his niece, invited friends); numbers tuned from what they do. The four weak points listed in fight.md and modes.md are re-measured here.

### Stage 3: release
Feras's own steps (ID verification, 2FA, the fee or subscription, the maturity questionnaire, turning on public access), then public to 16+ and the 100 engaged plays that open the game to all ages.

## Sources
- TSB passes and prices: roonby.com/2026/05/26/the-strongest-battlegrounds-all-game-pass-tier-list-and-best-ones-to-buy
- TSB roster and access: allthings.how/the-strongest-battlegrounds-character-roster-movesets-and-access-rules
- TSB accessories by kill count: allthings.how/the-strongest-battlegrounds-accessories-and-kill-requirements-2026
- Forsaken shop: allthings.how/forsaken-how-to-buy-with-robux-in-the-in-game-shop
- RIVALS loadouts, keys, modes: games.gg/roblox/guides/roblox-rivals-guide-modes-loadouts-keys-ranks
- Maturity labels: create.roblox.com/docs/production/promotion/content-maturity
- Kids and Select gate: create.roblox.com/docs/production/publishing/kids-and-select
- Server size 200: devforum.roblox.com/t/experience-join-improvements-server-size-join-queues-and-social-slots-reservations/2294621 (a 2025 post about 700 could not be opened)
- Session length: GameAnalytics 2025 Roblox report, cited by the coordinator, not re-checked here
- Animation reference: youtube.com/watch?v=fQ1_-vW-YzI
