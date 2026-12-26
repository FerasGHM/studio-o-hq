# Balance

How the game stays fair without banning things. Feras (26 Dec): the game should be balanced naturally, limits apply only to extreme cases, and every combo, chain or trap must have a way out for a player who does the right thing. The mechanics named here are specified in fight.md; this file explains why they exist.

## What other games do
| Game | What it does | What we take from it |
|---|---|---|
| The Strongest Battlegrounds (Roblox) | Every character has the same defence: block from the front, perfect block, three dashes on cooldowns, and "evasive", a dash that stands you up out of a knockdown early. Combos that cannot be escaped exist only after the attacker has made the defender waste the evasive. Guard-breaking moves and big moves leave their user stunned if they miss or are blocked. The developers keep patching out tricks that players discover (the guides list several removed techs) | Same defence for everyone. An escape on a cooldown that the attacker has to bait out. Missing a big move must cost something. Balance is ongoing work, not a launch state |
| Guilty Gear (console fighting game, as analysed by designer David Sirlin) | All characters share one set of defensive tools, so offence can differ wildly without anyone being helpless. Broad safety nets catch combos the designers never predicted: stun gets shorter the longer a combo runs, and a juggled character falls faster and faster. Burst, a combo escape, has its own meter that refills slowly | Do not try to predict every exploit; build safety nets that make every long sequence end by itself. Strong defences are rate-limited, not free |
| Street Fighter 6 and others (damage scaling) | Each further hit in a combo does less, so an 11-hit combo and a 69-hit combo can do about the same. Short combos stay worth learning and one mistake never costs a round | Keep damage scaling steep enough that long set-switch combos are for style and position, not for a one-touch KO |
| Killer Instinct | The defender can break a combo by guessing right; guessing wrong locks them out for 3 seconds | An escape should be a decision with a cost, so the attacker can play around it |
| Super Smash Bros. | A move used again and again gets weaker (stale moves), and the defender steers their own knockback to get out | Repeating the same move in one combo should stop working |
| Pokemon Unite, Genshin Impact (paid speed-ups) | Both cap how much progress a week or a day can bring: Unite caps coins earned per week, Genshin limits paid energy refills to a few per day | We considered a weekly cap on bought Essence; Feras chose no cap. Essence only buys a fixed list of skills, ultimates, elements and the second set (progression.md) |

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
| Pull and launch loops (Tide Whip into Geyser or Pillar, repeated) | A skill that lands a second time in the same combo has half its stun and no pull or lift, so the loop cannot be repeated | Guard blocks every pull. Perfect guard on the first hit staggers the attacker |
| A set of only guard-breaking skills | Guard-breaks are the slowest skills (0.38 s or more to start) and cost the most energy | A strike or any fast skill interrupts them before they land (strike beats break). Dash avoids them. A missed one leaves its user open for a full combo |
| A set of only defensive skills | It cannot win: defensive skills deal little or no damage and cost energy | Guard-break skills go through all three defensive skills, so a player cannot take a small lead and hide behind them until time runs out. Waiting out the 0.8 s and striking |
| Ranged skills from far away | Projectiles cost energy and can be blocked | Guard, Bulwark, Deflect, Tide Shell, or closing in with a rush skill |
| A team using several ultimates on one player | This is the one case with no answer for the victim, so it gets a rule: after being held in an ultimate, a fighter cannot be caught by another for 5 s | The ultimate itself is avoided like any other: it has the longest windup in the game |
| Fire and other ground effects | Burning never lands the knock-out (existing rule) | Leave the ground, or change it: water douses, earth covers |
| A player with more sets | Energy and the ultimate meter are shared across sets, so the second set has to be paid for from the same pool. In the simulation two sets beat one 55.1% of the time, at the edge of the 55% target | Quick Match only pairs players with the same number of sets. On a challenge pad the player sees who is standing there, with their number of sets shown over their head, before the battle starts, and can step off |

## Limits that remain, and why
Only where no natural answer exists.
| Limit | Reason |
|---|---|
| 2 sets | Feras's decision: each extra set multiplies what is possible in one fight |
| Half a health bar at most from one combo | A backstop behind damage scaling. Ordinary combos never reach it |
| 5 s protection after an ultimate | The team case above |

Not limited: how many elements a player owns, and how many defensive or guard-breaking skills go into one set.

## How it is checked before anyone plays
- The headless rules run plays every pair of sets with bots and reports win rates.
- A second run searches for infinites by trying long random and guided sequences against a still target and against a target that escapes, and fails the build if any sequence runs longer than 6.5 s or does more than half a health bar.
- Order of fixes when a number is off: first numbers (startup, recovery, energy, cooldown), then behaviour, and only last a rule or a limit.
- Every number lives in a config the servers read, so a number can be changed without publishing a new version.

## Sources
- TSB evasive, block, dashes: rblxguide.com/games/the-strongest-battlegrounds/updates/ragdoll-cancel-and-evasive
- TSB techs and patched tricks: rblxguide.com/games/the-strongest-battlegrounds/techs
- Guilty Gear's defensive design: sirlin.net/articles/designing-defensively-guilty-gear
- Damage scaling: superjumpmagazine.com/how-damage-scaling-holds-fighting-games-together
- Killer Instinct combo breakers: ki.infil.net/cbreaker.html
- Smash stale moves: ssbwiki.com/Stale
- Pokemon Unite weekly coin cap: comicbook.com/gaming/news/pokemon-unite-aeos-coin-weekly-cap
- Genshin's daily refill limit is from general knowledge, not re-checked here. Riot's published champion balance framework could not be opened.
