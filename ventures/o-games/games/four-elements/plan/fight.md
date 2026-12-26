# Fight system

How a fight works. What a player owns and how they get it is in PLAN.md and progression.md, not here. Builds on `src/shared/Fight.luau`, `Moves.luau`, `Arena.luau`. Existing combo limits, damage scaling, escape dash, air chase and slam rules stay.

## Buttons
Strike, guard, dash, jump, skill 1, skill 2, skill 3, ultimate, and the set tabs (the old element tabs, top right; two at launch). A player with one set sees no tabs.

## The six resources
Every fighter has the same six, whatever they own. These are the existing values in `Fight.K`, except energy refill, which drops from 11 to 6 per second.

| Resource | Size | Refills | Spent by |
|---|---|---|---|
| Health | 120 | Not during a round (slowly out of combat in Brawl) | Being hit |
| Energy | 100 | 6 per second | Skills (10 to 22 each), set switches (8, or 16 when used to cancel) |
| Cooldown | One timer per skill, 5 to 12 s | Runs whether or not that skill's set is the active one | Using that skill |
| Guard meter | 60 | 14 per second while not guarding | Blocking hits. At zero the guard breaks and the fighter is staggered |
| Ultimate meter | 100 | Dealing and taking damage; 30% faster below 35% health | Using any ultimate empties it, hit or miss |
| Dash and escape | Dash every 1.6 s; escape (breaks out of a combo) every 16 s | Time | Dodging |

Energy is the one that matters most for fairness: it is a single pool for all of a player's sets, so owning more sets gives more answers but not more skills per second. That only holds if energy, not cooldowns, is what stops a player: one set used non-stop spends about 5.4 energy a second and two sets about 11, so the refill is set to 6. The headless run checks that a two-set player does not land more skills per minute than a one-set player.

## Sets
- A set is 3 skills + 1 ultimate + a lead element. Skills and the ultimate may come from any elements the player owns. The lead element must be the element of one of the set's skills.
- A set may hold fewer than 3 skills while the player owns fewer. A skill may sit in more than one set.
- Sets are built at the Set Table or in the menu, never during a match.
- Each set tab shows its three skill icons in miniature and is coloured by its lead element.

## Switching sets mid-fight
- Tap a set tab, on the ground or in the air. Costs 8 energy, 0.35 s between switches (the existing element-switch values).
- After a landed hit, a switch cancels that move's recovery and costs 16 energy. This is the expert layer: strike, skill, switch, skill.
- Strikes take the new set's lead element at once.

### What keeps switching fair for a player with fewer sets
1. One energy pool, shared cooldowns for a skill that sits in two sets, and one ultimate meter (table above).
2. **Duel parity.** In 1v1 both players fight with the lower of their two set counts. Each picks which of their sets to bring on the versus screen (10 s).
3. **Same sets in the same match.** Matchmaking in every mode puts players with one set together and players with two sets together (modes.md).
4. **Telemetry check.** Win rate by set count at equal skill is tracked wherever mixed matches still happen. If players with 2 sets beat players with 1 set of the same skill more than 55% of the time, Duel parity is extended to Teams.

## Strikes and attunement
- Four strike chains exist, one per element, each a 4-hit chain with its own finisher: Fire knocks away and knocks down, Water pulls in, Earth launches high and hits hardest, Air is fastest and launches.
- The player's strikes use the current set's lead element at the start of a round and after a switch, then the element of the last skill used.
- Hands and aura show the attuned element at all times so the opponent can read which finisher is coming.
- A landed strike cancels into any skill or a set switch.

## Combo rules
These apply to every sequence of hits, whatever it is made of, so they also stop combos nobody has found yet. Why they exist is in balance.md.
- **Shrinking stun and damage:** each further hit in a combo stuns for less time and does less damage (existing).
- **Time limit:** a combo is forced to end in a knockdown after 6.5 s (existing).
- **Faster falling:** a launched fighter falls faster the longer they are kept in the air.
- **No repeats:** a skill that lands a second time in the same combo has half its stun and no pull, push or lift.
- **Damage ceiling:** one combo removes at most half of a full health bar.
- **Escape:** the defender can break out of any combo at any moment, once every 16 s (existing). The attacker can see whether the defender's escape is ready.
- **Getting up:** 0.5 s of protection after a knockdown (existing).
- **Ultimate protection:** a fighter who was held in an ultimate scene cannot be caught by another ultimate for 5 s.
- **Missing costs:** every skill with 10 or more damage that misses or is perfectly guarded leaves its user unable to act for at least 0.3 s.

## Defence
- **Guard (hold):** blocks strikes and most skills from the front; guard-break skills go through.
- **Perfect guard (tap within 0.18 s of the hit):** no chip damage, attacker is staggered 0.5 s.
- **Dash and escape:** existing rules (resources table).
- **Defensive skills:** one per element, all basic skills, startup 0.1 s, active 0.8 s (table below).
- **Telegraph rule:** every skill with 10 or more damage has at least 0.35 s startup, a windup pose unique to it, and its own sound. Ultimates have at least 0.55 s.
- **Triangle:** strike beats guard-break windup; guard beats strike; guard-break beats guard; dash escapes all three at the cost of its recharge.

## Skills (28: 7 per element; 3 basic, 4 advanced; 20 at launch, 8 in drops)
Jobs: Rush (close distance), Zone (hit from range), Launch (start air combos), Pull/Push (control position), Break (beats guard), Defend, Trap (control an area).
The 24 existing skills keep their numbers in `Moves.luau`. Four are new (marked NEW). Twenty are in the game at launch: every basic skill and two advanced per element, one of which breaks guard so every element has an answer to defence. The other eight arrive one at a time (drop schedule in progression.md); the trapping and pulling skills come last because they are the hardest to balance.

| Element | Skill | Tier | Available | Job | What it does |
|---|---|---|---|---|---|
| Fire | Ember Rush | Basic | Day one | Rush | Burning dash through the enemy; in the air becomes Meteor Heel, a slam |
| Fire | Flare Burst | Basic | Day one | Push | Cone blast that knocks down and sets the ground alight |
| Fire | Backdraft (NEW) | Basic | Day one | Defend | Counter stance for 0.8 s. If struck, the hit is cancelled and a burst knocks the attacker down (8 damage). 10 s cooldown, 14 energy. Does not stop guard-break skills |
| Fire | Cinder Kick | Advanced | Day one | Launch | Rising kick; in the air a three-hit wheel |
| Fire | Firebomb | Advanced | Drop 1 | Zone | Thrown bomb, large burning blast where it lands |
| Fire | Solar Ring | Advanced | Drop 5 | Trap | Ring of fire around you, knocks down everyone close |
| Fire | Comet Drive | Advanced | Day one | Break | Long charging dash that breaks guard |
| Water | Tide Whip | Basic | Day one | Pull | Long whip that drags the enemy to you |
| Water | Geyser | Basic | Day one | Launch | Water column under the enemy, high launch |
| Water | Tide Shell (NEW) | Basic | Day one | Defend | Bubble for 0.8 s that absorbs one hit of any size, then bursts and soaks the ground (radius 6). 10 s cooldown, 14 energy. Guard-break skills pop it but deal half damage |
| Water | Slipstream | Advanced | Day one | Rush | Fast slide that passes through attacks untouched |
| Water | Undertow | Advanced | Day one | Break | Low sweep that breaks guard and knocks down |
| Water | Frost Lance | Advanced | Drop 2 | Zone | Fast ice projectile with a long stun |
| Water | Maelstrom | Advanced | Drop 6 | Trap | Whirlpool that hits four times and pulls inward |
| Earth | Stone Shot | Basic | Day one | Zone | Thrown rock, strong push |
| Earth | Pillar | Basic | Day one | Launch | Stone pillar under the enemy, high launch |
| Earth | Bulwark | Basic | Day one | Defend | Raises a wall that blocks movement and projectiles and stays in the arena until broken (45 health) |
| Earth | Quake | Advanced | Day one | Break | Ground slam around you, breaks guard; from the air becomes Crater Drop |
| Earth | Fault Line | Advanced | Day one | Zone | Crack that travels in a line and launches |
| Earth | Boulder Charge | Advanced | Drop 3 | Rush | Rolling charge that breaks guard |
| Earth | Sandstorm (NEW) | Advanced | Drop 8 | Trap | Dust cloud, radius 9, 5 s. Fighters inside are hidden from players outside and lose target lock. 12 s cooldown, 16 energy. Air skills blow it away |
| Air | Gust Palm | Basic | Day one | Push | Quick palm that throws the enemy far |
| Air | Skystep | Basic | Day one | Launch | Leaping dash that carries you and the enemy up |
| Air | Deflect (NEW) | Basic | Day one | Defend | Spinning gust for 0.8 s. Projectiles are sent back at their owner; a strike or rush that touches it is pushed away 20 studs with no damage. Does not stop guard-break skills. 10 s cooldown, 14 energy |
| Air | Cyclone | Advanced | Drop 4 | Trap | Small tornado, three hits, lifts |
| Air | Crescent | Advanced | Day one | Zone | Fastest projectile in the game |
| Air | Downburst | Advanced | Day one | Break | Slams an airborne enemy into the ground |
| Air | Vacuum | Advanced | Drop 7 | Pull | Line of wind that drags the enemy to you |

Balance rule for new players: a set made only of one element's three basic skills must win at least 45% against any other set at equal skill in the headless balance run and in live data.

## Ultimates (12: 3 per element)
One hit starts a short scene that holds both fighters (existing `cine` data). An ultimate that misses still empties the meter.

| Element | Ultimate | Kind | What it is |
|---|---|---|---|
| Fire | Inferno | Basic | Wide cone of flame, four beats |
| Fire | Sunfall | Basic | A small sun dropped on a point |
| Fire | Firebird | Guardian | You become a firebird and dive through the enemy |
| Water | Great Wave | Basic | A wall of water down a wide lane |
| Water | Abyss | Basic | Whirlpool around you that lifts everyone in it |
| Water | Leviathan | Guardian | A sea serpent rises under the enemy and drags them down |
| Earth | Upheaval | Basic | The ground around you erupts |
| Earth | Mountainfall | Basic | One enormous rock, the hardest single hit |
| Earth | Colossus | Guardian | A stone giant's fist comes down |
| Air | Tempest | Basic | A storm in front of you, five beats |
| Air | Skybreaker | Basic | You carry the enemy into the sky and throw them down |
| Air | Eye of the Storm | Guardian | A storm centred on you that throws everyone outward |

Guardian ultimates deal the same total damage band as basic ones (29 to 39). They are a different tool and a trophy, not a stronger one. How ultimates are obtained is in PLAN.md section 1.

## Teams and many fighters
- Soft target lock on the nearest enemy in front; tap an enemy to hold lock.
- No friendly fire from moves. Arena states (fire, steam, mud) hurt and slow everyone.
- An ultimate scene holds only the user and the first enemy hit; others keep fighting but cannot hit either of them during the scene.
- In Brawl a fighter hit by a third player during a combo gets the escape dash refunded.
