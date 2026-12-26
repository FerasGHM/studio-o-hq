# Fight system

How a fight works. What a player owns and how they get it is in PLAN.md and progression.md, not here. Builds on `src/shared/Fight.luau`, `Moves.luau`, `Arena.luau`. Existing combo limits, damage scaling, escape dash, air chase and slam rules stay.

## Buttons
Strike, guard, dash, jump, skill 1, skill 2, skill 3, ultimate, and the set tabs (the old element tabs, top right; two). A player with one set sees no tabs.

## The six resources
Every fighter has the same six, whatever they own. These are the existing values in `Fight.K`, except energy refill, which drops from 11 to 3 per second. Every number on this page marked "tested" comes from the bot simulation (`sim/final.rules` and `sim/RESULTS.md` on branch `claude/project-thread-rbavr9`); they were tuned as one set and are taken together.

| Resource | Size | Refills | Spent by |
|---|---|---|---|
| Health | 120 | Not during a round (slowly out of combat in Brawl) | Being hit |
| Energy | 100 | 3 per second (tested) | Skills (10 to 22 each), set switches (8, or 16 when used to cancel) |
| Cooldown | One timer per skill, 4 to 12 s | Runs whether or not that skill's set is the active one | Using that skill |
| Guard meter | 60 | 14 per second while not guarding | Blocking hits. At zero the guard breaks and the fighter is staggered |
| Ultimate meter | 100 | Dealing and taking damage; 30% faster below 35% health | Using any ultimate empties it, hit or miss |
| Dash and escape | Dash every 1.6 s; escape (breaks out of a combo) every 16 s | Time | Dodging |

What limits a player is cooldowns, not energy. In the simulation a one-set player never had to wait for energy, even at 3 a second. Energy matters for a two-set player: it is a single pool for both sets, so the second set gives more answers but its skills still have to be paid for from the same pool. Cooldowns are per skill and keep running whichever set is active.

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
2. **Quick Match pairs equal set counts.** One-set players meet one-set players and two-set players meet two-set players (modes.md).
3. **Challenge pads are a choice.** On a pad everyone fights with all the sets they own. Each player's number of sets shows over their head while they stand there, so nobody is surprised.
4. **Checked in the simulation.** Two sets beat one set 55.1% of the time at equal skill. The target is under 55%, so this is at the edge and not solved.

## Strikes and attunement
- Four strike chains exist, one per element, each a 4-hit chain with its own finisher: Fire knocks away and knocks down, Water pulls in, Earth launches high and hits hardest, Air is fastest and launches.
- The player's strikes use the current set's lead element at the start of a round and after a switch, then the element of the last skill used.
- Hands and aura show the attuned element at all times so the opponent can read which finisher is coming.
- A landed strike cancels into any skill or a set switch.

## Combo rules
These apply to every sequence of hits, whatever it is made of, so they also stop combos nobody has found yet. Why they exist is in balance.md.
- **Counted per victim:** every limit below is counted on the fighter being hit and is shared by everyone hitting them. A second attacker joining does not reset anything (the current code resets; that is a bug to fix).
- **Shrinking stun and damage:** each further hit in a combo stuns for less time and does less damage (existing).
- **Time limit:** a combo is forced to end in a knockdown after 6.5 s (existing). This counts the combo only. An ultimate scene inside it runs on top, so the longest time without control seen in the simulation is 10.9 s.
- **Faster falling:** a launched fighter falls faster the longer they are kept in the air.
- **No repeats:** a skill that lands a second time in the same combo has half its stun and no pull, push or lift.
- **Damage ceiling:** one combo removes at most half of a full health bar.
- **Escape:** the defender can break out of any combo at any moment, once every 16 s (existing). The attacker can see whether the defender's escape is ready.
- **Getting up:** 0.5 s of protection after a knockdown (existing).
- **Ultimate protection:** a fighter who was held in an ultimate scene cannot be caught by another ultimate for 5 s.
- **Missing costs:** every skill with 10 or more damage that misses or is perfectly guarded leaves its user unable to act for at least 0.3 s.

## Defence
- **Guard (hold):** blocks strikes and most skills from the front; guard-break skills go through.
- **Perfect guard (tap within 0.18 s of the hit):** no chip damage, attacker is staggered 0.8 s (tested; was 0.5).
- **Dash and escape:** existing rules (resources table).
- **Defensive skills:** one per element, all basic skills, startup 0.1 s, active 0.8 s (table below).
- **Telegraph rule:** every skill with 10 or more damage has at least 0.35 s startup, a windup pose unique to it, and its own sound. Ultimates have at least 0.55 s.
- **Triangle:** strike beats guard-break windup; guard beats strike; guard-break beats guard; dash escapes all three at the cost of its recharge.

## Skills (20: 5 per element; 3 basic, 2 advanced)
Jobs: Rush (close distance), Zone (hit from range), Launch (start air combos), Pull/Push (control position), Break (beats guard), Defend.
Seventeen of these exist already and keep their numbers in `Moves.luau`. Three are new (marked NEW). Each element has three basic skills, one of them defensive, and two advanced skills, one of which breaks guard so every element has an answer to defence. Seven skills that exist in the current build are not in this version: Firebomb, Solar Ring, Frost Lance, Maelstrom, Boulder Charge, Cyclone, Vacuum.

| Element | Skill | Tier | Job | What it does |
|---|---|---|---|---|
| Fire | Ember Rush | Basic | Rush | Burning dash through the enemy; in the air becomes Meteor Heel, a slam. |
| Fire | Flare Burst | Basic | Push | Cone blast that knocks down and sets the ground alight |
| Fire | Backdraft (NEW) | Basic | Defend | Counter stance for 0.8 s. If struck, the hit is cancelled and a burst knocks the attacker down (13 damage). 5 s cooldown, 14 energy. Does not stop guard-break skills |
| Fire | Cinder Kick | Advanced | Launch | Rising kick; in the air a three-hit wheel |
| Fire | Comet Drive | Advanced | Break | Long charging dash that breaks guard |
| Water | Tide Whip | Basic | Pull | Long whip that drags the enemy to you |
| Water | Geyser | Basic | Launch | Water column under the enemy, high launch |
| Water | Tide Shell (NEW) | Basic | Defend | Bubble for 0.8 s that absorbs one hit of any size, then bursts and soaks the ground (radius 6). 5 s cooldown, 14 energy. Guard-break skills pop it but deal half damage |
| Water | Slipstream | Advanced | Rush | Fast slide that passes through attacks untouched |
| Water | Undertow | Advanced | Break | Low sweep that breaks guard and knocks down |
| Earth | Stone Shot | Basic | Zone | Thrown rock, strong push |
| Earth | Pillar | Basic | Launch | Stone pillar under the enemy, high launch |
| Earth | Bulwark | Basic | Defend | Raises a wall that blocks movement and projectiles and stays in the arena until broken (45 health) |
| Earth | Quake | Advanced | Break | Ground slam around you, breaks guard; from the air becomes Crater Drop |
| Earth | Fault Line | Advanced | Zone | Crack that travels in a line and launches |
| Air | Gust Palm | Basic | Push | Quick palm that throws the enemy far |
| Air | Skystep | Basic | Launch | Leaping dash that carries you and the enemy up |
| Air | Deflect (NEW) | Basic | Defend | Spinning gust for 0.8 s. Projectiles are sent back at their owner; a strike or rush that touches it is pushed away 8 studs with no damage, close enough for the defender to hit back. Does not stop guard-break skills. 4 s cooldown, 14 energy |
| Air | Crescent | Advanced | Zone | Fastest projectile in the game |
| Air | Downburst | Advanced | Break | Slams an airborne enemy into the ground |

Balance rule for new players: a set made only of one element's three basic skills must win at least 45% against any other set at equal skill in the headless balance run and in live data.

## Tested skill numbers
From the simulation. Cooldown in seconds / damage. For skills with several hits the damage is per hit as defined in `sim/final.rules`, which holds every exact value.

| Element | Skills |
|---|---|
| Fire | Ember Rush 9 / 8, Flare Burst 7 / 12, Backdraft 5 / 13, Cinder Kick 12 / 5, Comet Drive 9 / 16 |
| Water | Tide Whip 12 / 4.5, Geyser 6 / 11, Tide Shell 5 / none, Slipstream 12 / 3, Undertow 7 / 16 |
| Earth | Stone Shot 9 / 6, Pillar 12 / 7.5, Bulwark 8 / 6.5, Quake 9 / 17, Fault Line 12 / 8.5 |
| Air | Gust Palm 8 / 5.5, Skystep 11 / 4, Deflect 4 / none, Crescent 12 / 5, Downburst 6 / 15 |

- **Windups:** Ember Rush, Undertow, Downburst, Flare Burst and Geyser 0.35 s; Comet Drive 0.38; Quake 0.40; Slipstream 0.12.
- **Recovery:** Slipstream and Skystep 0.25 s; Cinder Kick 0.42; Deflect 0.05.
- **Strikes:** Earth 4.6 three times then 7.4; Water 4 three times then 6.4; Fire and Air unchanged.

### Known weak points after the simulation
These are not solved and are the first things to tune:
- Sets built on Air's basic skills win 42% (target 45%).
- Fighting from long range wins 38%.
- Two sets beat one set 55.1% (target under 55%).
- A bug in the current game: it always handles the first fighter first each step, which wins that fighter 53% of even fights. The order must alternate each step.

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
