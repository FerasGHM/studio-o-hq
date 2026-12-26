# Fight system

Builds on `src/shared/Fight.luau`, `Moves.luau`, `Arena.luau`. Existing combo limits, damage scaling, escape dash, air chase and slam rules stay.

## Buttons
Strike, guard, dash, jump, skill 1, skill 2, skill 3, ultimate, and up to four set tabs (the old element tabs, top right). A player with one set sees no tabs.

## Sets
- A set is 3 skills + 1 ultimate + a lead element. Skills and the ultimate may come from any elements the player owns. The lead element must be the element of one of the set's skills.
- A set may have fewer than 3 skills while the player owns fewer. A skill may sit in more than one set.
- Players edit sets at the Set Table in the lobby or in the menu. Sets cannot be edited during a match.
- Each set tab shows the three skill icons in miniature and is coloured by its lead element.

## Switching sets mid-fight
- Tap a set tab. Works on the ground or in the air.
- Costs 15 energy. Switch cooldown 4 s.
- After a landed hit, a switch cancels that move's recovery (the old switch-cancel). This is the expert layer: strike, skill, switch, skill.
- Strikes take the new set's lead element at once.

### What keeps it fair for players with fewer sets
1. **One energy pool** (100, existing regeneration). Every skill and every switch spends it. More sets give more answers, not more damage per second.
2. **Shared cooldowns.** A skill in two sets has one cooldown. Every skill in a set you are not on keeps cooling down normally.
3. **One ultimate meter** for all sets. Using any ultimate empties it.
4. **Duel parity.** In 1v1 (casual and ranked) both players fight with the lower of their two set counts. Each picks which of their sets to bring on the versus screen (10 s).
5. **Slots cannot be bought.** They are earned through the story or by playing fights (progression.md).
6. **Newcomer matching.** Players in their first 10 fights meet bots and each other (modes-lobby.md).
7. **Telemetry check.** Win rate by set count at equal rating is tracked. If 4-set players beat 1-set players of the same rating more than 55% of the time in Teams or Brawl, parity is extended to those modes.

## Strikes and attunement
- Four strike chains exist, one per element, each a 4-hit chain with its own finisher: Fire knocks away and knocks down, Water pulls in, Earth launches high and hits hardest, Air is fastest and launches.
- The player's strikes use the current set's lead element at the start of a round and after a switch, then the element of the last skill used.
- Hands and aura show the attuned element at all times so the opponent can read which finisher is coming.
- A landed strike cancels into any skill or a set switch.

## Defence
- **Guard (hold):** blocks strikes and most skills from the front; guard-break skills go through.
- **Perfect guard (tap within 0.2 s of the hit):** no chip damage, attacker is staggered 0.5 s.
- **Dash:** existing rules. One charge, 2.5 s recharge.
- **Defensive skills:** one per element, all basic skills, startup 0.1 s, active 0.8 s (table below).
- **Telegraph rule:** every skill with 10 or more damage has at least 0.35 s startup, a windup pose unique to it, and its own sound. Ultimates have at least 0.55 s.
- **Triangle:** strike beats guard-break windup; guard beats strike; guard-break beats guard; dash escapes all three at the cost of its recharge.
- **Comeback:** the ultimate meter fills 30% faster for a fighter below 35% health.

## Skills (28: 7 per element; 3 basic, 4 advanced)
Jobs: Rush (close distance), Zone (hit from range), Launch (start air combos), Pull/Push (control position), Break (beats guard), Defend, Trap (control an area).
The 24 existing skills keep their numbers in `Moves.luau`. Four are new (marked NEW).

| Element | Skill | Tier | Job | What it does |
|---|---|---|---|---|
| Fire | Ember Rush | Basic | Rush | Burning dash through the enemy; in the air becomes Meteor Heel, a slam |
| Fire | Flare Burst | Basic | Push | Cone blast that knocks down and sets the ground alight |
| Fire | Backdraft (NEW) | Basic | Defend | Counter stance for 0.8 s. If struck, the hit is cancelled and a burst knocks the attacker down (8 damage). 10 s cooldown, 14 energy. Does not stop guard-break skills |
| Fire | Cinder Kick | Advanced | Launch | Rising kick; in the air a three-hit wheel |
| Fire | Firebomb | Advanced | Zone | Thrown bomb, large burning blast where it lands |
| Fire | Solar Ring | Advanced | Trap | Ring of fire around you, knocks down everyone close |
| Fire | Comet Drive | Advanced | Break | Long charging dash that breaks guard |
| Water | Tide Whip | Basic | Pull | Long whip that drags the enemy to you |
| Water | Geyser | Basic | Launch | Water column under the enemy, high launch |
| Water | Tide Shell (NEW) | Basic | Defend | Bubble for 0.8 s that absorbs one hit of any size, then bursts and soaks the ground (radius 6). 10 s cooldown, 14 energy. Guard-break skills pop it but deal half damage |
| Water | Slipstream | Advanced | Rush | Fast slide that passes through attacks untouched |
| Water | Undertow | Advanced | Break | Low sweep that breaks guard and knocks down |
| Water | Frost Lance | Advanced | Zone | Fast ice projectile with a long stun |
| Water | Maelstrom | Advanced | Trap | Whirlpool that hits four times and pulls inward |
| Earth | Stone Shot | Basic | Zone | Thrown rock, strong push |
| Earth | Pillar | Basic | Launch | Stone pillar under the enemy, high launch |
| Earth | Bulwark | Basic | Defend | Raises a wall that blocks movement and projectiles and stays in the arena until broken (45 health) |
| Earth | Quake | Advanced | Break | Ground slam around you, breaks guard; from the air becomes Crater Drop |
| Earth | Fault Line | Advanced | Zone | Crack that travels in a line and launches |
| Earth | Boulder Charge | Advanced | Rush | Rolling charge that breaks guard |
| Earth | Sandstorm (NEW) | Advanced | Trap | Dust cloud, radius 9, 5 s. Fighters inside are hidden from players outside and lose target lock. 12 s cooldown, 16 energy. Air skills blow it away |
| Air | Gust Palm | Basic | Push | Quick palm that throws the enemy far |
| Air | Skystep | Basic | Launch | Leaping dash that carries you and the enemy up |
| Air | Deflect (NEW) | Basic | Defend | Spinning gust for 0.8 s. Projectiles are sent back at their owner; a strike or rush that touches it is pushed away 20 studs with no damage. 10 s cooldown, 14 energy |
| Air | Cyclone | Advanced | Trap | Small tornado, three hits, lifts |
| Air | Crescent | Advanced | Zone | Fastest projectile in the game |
| Air | Downburst | Advanced | Break | Slams an airborne enemy into the ground |
| Air | Vacuum | Advanced | Pull | Line of wind that drags the enemy to you |

Balance rule for new players: a set made only of one element's three basic skills must win at least 45% against any other set at equal rating in the headless balance run and in live data.

## Ultimates (12: 3 per element)
One hit starts a short scene that holds both fighters (existing `cine` data). An ultimate that misses still empties the meter.

| Element | Ultimate | How it is obtained | What it is |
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

Guardian ultimates deal the same total damage band as basic ones (29 to 39). They are a different tool and a trophy, not a stronger one.

## Teams and many fighters
- Soft target lock on the nearest enemy in front; tap an enemy to hold lock.
- No friendly fire from moves. Arena states (fire, steam, mud) hurt and slow everyone.
- An ultimate scene holds only the user and the first enemy hit; others keep fighting but cannot hit either of them during the scene.
- In Brawl and Crown a fighter hit by a third player during a combo gets the escape dash refunded.

## Later (not at launch)
- **Forms:** two side-grade versions of each skill, earned by using it.
- **Styles:** one trade-off perk per player (second dash with slower recharge, perfect guards fill the ultimate, and so on).
