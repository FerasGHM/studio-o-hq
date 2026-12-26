# Balance

How the game stays fair without banning things. Feras (26 Dec): the game should be balanced naturally, limits apply only to extreme cases, and every combo, chain or trap must have a way out for a player who does the right thing. The mechanics named here are specified in fight.md; this file explains why they exist and how balance is kept after launch.

## What other games do
| Game | What it does | What we take from it |
|---|---|---|
| The Strongest Battlegrounds (Roblox) | Every character has the same defence: block from the front, perfect block, three dashes on cooldowns, and "evasive", a dash that stands you up out of a knockdown early. Combos that cannot be escaped exist only after the attacker has made the defender waste the evasive. Guard-breaking moves and big moves leave their user stunned if they miss or are blocked. The developers keep patching out tricks that players discover (the guides list several removed techs) | Same defence for everyone. An escape on a cooldown that the attacker has to bait out. Missing a big move must cost something. Balance is ongoing work, not a launch state |
| Guilty Gear (console fighting game, as analysed by designer David Sirlin) | All characters share one set of defensive tools, so offence can differ wildly without anyone being helpless. Broad safety nets catch combos the designers never predicted: stun gets shorter the longer a combo runs, and a juggled character falls faster and faster. Burst, a combo escape, has its own meter that refills slowly | Do not try to predict every exploit; build safety nets that make every long sequence end by itself. Strong defences are rate-limited, not free |
| Street Fighter 6 and others (damage scaling) | Each further hit in a combo does less, so an 11-hit combo and a 69-hit combo can do about the same. Short combos stay worth learning and one mistake never costs a round | Keep damage scaling steep enough that long set-switch combos are for style and position, not for a one-touch KO |
| Killer Instinct | The defender can break a combo by guessing right; guessing wrong locks them out for 3 seconds | An escape should be a decision with a cost, so the attacker can play around it |
| Super Smash Bros. | A move used again and again gets weaker (stale moves), and the defender steers their own knockback to get out | Repeating the same move in one combo should stop working |
| Pokemon Unite, Genshin Impact (paid speed-ups) | Both cap how much progress a week or a day can bring: Unite caps coins earned per week, Genshin limits paid energy refills to a few per day | We considered a weekly cap on bought Essence; Feras chose to release fewer things to buy at a time (progression.md) |

Sources are listed at the end.

## The four ideas the game is balanced on
1. **Everyone has the same defence.** Guard, perfect guard, dash and escape do not depend on what a player owns (fight.md, the six resources).
2. **Everything strong can be seen coming and has an answer.** The telegraph rule and the triangle (fight.md, defence). The table below gives the answer to each kind of threat.
3. **Every sequence ends by itself.** The combo rules (fight.md) make stun, lift and damage shrink until the combo falls apart, whatever moves it is made of. These rules are general, so they also catch combos nobody has found yet.
4. **Strong choices cost something else.** Energy is one pool. A big skill that misses leaves its user open. A set built for one thing is weak to its counter.

## Every threat and its way out
| Threat | Why it does not need a ban | The way out, if done correctly |
|---|---|---|
| Long combos from switching sets | Stun and damage shrink with every hit; the combo is forced to end at 6.5 s; one combo cannot take more than half of a health bar | The escape (every 16 s) breaks out at any moment. If it is on cooldown, the combo still ends by itself. An attacker who wants a full combo must first bait the escape |
| Pull and trap loops (Tide Whip or Vacuum into Maelstrom, Cyclone or Solar Ring, repeated) | A skill that lands a second time in the same combo has half its stun and no pull or lift, so the loop cannot be repeated | Guard blocks every pull. Dashing outward leaves a trap between its hits. Perfect guard on the first hit staggers the attacker |
| A set of only guard-breaking skills | Guard-breaks are the slowest skills (0.38 s or more to start) and cost the most energy | A strike or any fast skill interrupts them before they land (strike beats break). Dash avoids them. A missed one leaves its user open for a full combo |
| A set of only defensive skills | It cannot win: defensive skills deal little or no damage and cost energy | Guard-break skills go through all three defensive skills, so a player cannot take a small lead and hide behind them until time runs out. Waiting out the 0.8 s and striking |
| Sandstorm (hiding in dust) | It lasts 5 s on a 12 s cooldown and covers a fixed spot | Any Air skill blows it away. Area skills hit inside it. Walking out of the cloud restores sight and target lock |
| Ranged skills from far away | Projectiles cost energy and can be blocked | Guard, Bulwark, Deflect, Tide Shell, or closing in with a rush skill |
| A team using several ultimates on one player | This is the one case with no answer for the victim, so it gets a rule: after being held in an ultimate, a fighter cannot be caught by another for 5 s | The ultimate itself is avoided like any other: it has the longest windup in the game |
| Fire and other ground effects | Burning never lands the knock-out (existing rule) | Leave the ground, or change it: water douses, earth covers |
| A player with more sets | Energy, cooldowns and the ultimate meter are shared across sets, and matches are made between players with the same number of sets | In 1v1 both players always use the same number; Teams and Brawl match by set count |

## Limits that remain, and why
Only where no natural answer exists, or where a wrong launch number could not be taken back.
| Limit | Reason | Will it loosen |
|---|---|---|
| 2 sets at launch | Feras's decision: each extra set multiplies what is possible in one fight, so sets 3 and 4 are added once the game is understood | Yes, by a config value |
| Half a health bar at most from one combo | A backstop behind damage scaling. Ordinary combos never reach it | May rise |
| 5 s protection after an ultimate | The team case above | No |
| Skills released in drops | Feras's decision: buying Essence is not capped, but fewer things are on sale at launch. 20 of the 28 skills at launch, then one every two weeks, the trapping and pulling skills last (progression.md) | All 28 after 16 weeks |

Not limited: how many elements a player owns, and how many defensive, guard-breaking or trapping skills go into one set.

## Keeping it balanced after launch
- **Before every release:** the headless rules run plays every pair of sets with bots and reports win rates. A second run searches for infinites by trying long random and guided sequences against a still target and against a target that escapes, and fails the build if any sequence runs longer than 6.5 s or does more than half a health bar.
- **Live:** pick rate and win rate for every skill, ultimate and common set, split by skill band, read weekly. A skill in more than 35% of sets, or winning more than 55% at equal skill, is adjusted. A skill under 5% pick rate is strengthened.
- **Order of fixes:** first numbers (startup, recovery, energy, cooldown), then behaviour, and only last a rule or a limit.
- **Speed:** numbers live in the live config, so a discovered exploit is closed in hours without a new release. Balance notes are posted in the lobby so players see what changed.
- **Cadence:** small adjustments every two weeks.

## Sources
- TSB evasive, block, dashes: rblxguide.com/games/the-strongest-battlegrounds/updates/ragdoll-cancel-and-evasive
- TSB techs and patched tricks: rblxguide.com/games/the-strongest-battlegrounds/techs
- Guilty Gear's defensive design: sirlin.net/articles/designing-defensively-guilty-gear
- Damage scaling: superjumpmagazine.com/how-damage-scaling-holds-fighting-games-together
- Killer Instinct combo breakers: ki.infil.net/cbreaker.html
- Smash stale moves: ssbwiki.com/Stale
- Pokemon Unite weekly coin cap: comicbook.com/gaming/news/pokemon-unite-aeos-coin-weekly-cap
- Genshin's daily refill limit is from general knowledge, not re-checked here. Riot's published champion balance framework could not be opened.
