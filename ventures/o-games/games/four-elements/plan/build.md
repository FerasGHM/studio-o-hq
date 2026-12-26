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

## Build order
Agents on a lower model build this. Each agent owns one folder, works from the written interfaces, ships headless tests with its work, and never edits another stream's folder.

**Stage 0, one agent, nothing else starts first.** Split into three places and the folder layout above; schema v3 with migration; the content tables as empty typed shells; written interfaces between streams (rules API, data API, remote list, UI events); CI that runs syntax, rules and balance tests on every push.

**Stage 1, in parallel.**
| Stream | Delivers | Done when |
|---|---|---|
| A. Fight | Sets, mid-fight switching and its fairness rules, attunement, three new skills, telegraph rule, combo rules, team and many-fighter rules, the infinite-search test (balance.md) | Headless: balance run within the 45 to 55% band for basic-only sets; the infinite search finds nothing over 6.5 s or half a health bar; 1-set versus 2-set win rate reported |
| B. Progression | Essence earn and spend, fights-played gates, tailored daily quests, save and migration | Economy run hits the pace table within 15% |
| C. Lobby | Plaza, four temples, the empty Event Ground, all stations, menu, Choice Room | Every station reachable in 3 taps from the menu; 30 players at 30 fps on the lowest tier |
| D. Modes | Queues, reserved servers, bots fill, Duel, Teams, Brawl, Quick Match and the challenge pads, arenas | Bot load test per mode inside the frame budget; a match always starts within 25 s |
| E. Shop | Passes, catalogue, try-on mirror, limited items, Essence packs and boost, receipts | Every product grants exactly once under repeated and interrupted receipts |
| F. Animation and feel | First the benchmark skill and ultimate, and nothing else until they pass. Then every other move, old ones included, brought to that bar; feel features | Auditor's blind comparison against the reference for the benchmark, then against the benchmark for every other move |
| G. Platform | Analytics events, live config, anti-cheat checks, staging, load-test harness | Dashboards show the funnel and balance tables from a bot run |
| H. Story | Chapter framework and the Guardian pattern system (shared with stream I), the Fight, Run and Puzzle chapter kinds and the enemy kit, then the 41 chapters (9 per temple and 5 around them). After the framework lands this splits into one agent per temple | Bot players at three skill levels finish every chapter; each temple measures about 1.5 hours |
| I. Guardian Fights | The four Guardians at three levels, scaling for 1 to 4 players | Bot players clear Challenger in under 10% of first attempts and over 60% by the tenth; four players at 30 fps on the lowest tier |

**Stage 2.** Integration; the Auditor's gate with a clean context; a private test with real players (Feras, his niece, invited friends); tuning from the numbers.

**Stage 3.** Public launch to 16+, then the push for the 100 engaged plays that open the game to all ages.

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
