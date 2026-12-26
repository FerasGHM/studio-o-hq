# Bot simulation of the first version

Numbers only. Nothing here is part of the game, and the game's files are not changed.

| File | What it does |
|---|---|
| `config.luau` | Every rule, price and payout that can be changed |
| `fight.luau`, `moves.luau` | A copy of the game's fight rules with the plan's rules added, and the 20 first-version skills |
| `brain.luau` | The players: 8 skill levels, 5 play styles |
| `match.luau`, `run.luau`, `all.sh` | Duel, Teams, Brawl, Quick Match against challenge pads. `./all.sh 1` runs about 25,000 matches in 5 minutes on 4 cores, then `python3 analyze.py` prints the tables |
| `final.rules` | The skill numbers that were tested together. `config.luau` holds the starting rules; this file goes on top |
| `tour.py`, `tune.py` | Every possible set against others; automatic tuning of skill numbers |
| `mirror.luau` | Measures the advantage of being handled first, in the game's own code |
| `exploit.luau` | Searches for combos nobody designed |
| `fixes.sh`, `fixes.py` | Tries a rule change, for example `./fixes.sh name pop 2400 EmberRush.startup=0.35` prints the commands to run |
| `guardian.py` | Guardian Fights with 1 to 4 players |
| `economy.py` | Follows thousands of players until they own everything. `CHANGE='{"pay.loss":40}' python3 economy.py` tries another number |
| `queues.py` | How often players meet real people, by how many are online |
| `RESULTS.md`, `RESULTS-round1.md` | The final run and the first run of 26 Dec 2026 |

Needs Lune 0.10 and Python 3. Raw output goes to `out/`, which is not saved in git.

## What is assumed, because the plan gives no number
- Skill levels come from the game's own bots, spread from 4 to 8 levels. Bots also guard ahead of time, as people do.
- Fast falling in combos: 40% more gravity per second in the air. Brawl healing: 4 health a second after 6 s without damage.
- Deflect pushes back strikes and rushes, and does not stop area skills.
- Defensive stances take 0.2 s to recover from. The ultimate meter starts empty each round.
- 45 s of queue and menus between Quick Matches. The plan assumes about 4 minutes a match in total; both were run.
- Guardians have no health or attack numbers in the plan. They were set so that an average player alone clears the first try 7% of the time, so only the comparison between team sizes means anything.
- A revive gives back half health, and at most half of a Guardian's ordinary attacks threaten everyone. Neither is in the plan.
- Player types and the time a story chapter takes come from the plan's own targets, not from data.

Runs of all modes use the Plaza Ring ground. The other arenas, story enemies and real network delay are not simulated.
The simulation cannot say whether the game is fun.
