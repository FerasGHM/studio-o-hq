# First run, 26 Dec 2026 (replaced by RESULTS.md)

**Two things in this run were wrong. Use RESULTS.md for decisions.**
- The bots did not hit back after a good block, so "constant attackers win 66%, careful players 35%" was overstated. With bots that hit back and the same rules it is about 55 to 45.
- The first fighter was always handled first in each step, which is worth 3 points (53.0% in 3,000 even fights of the game's own code). Single figures here can be off by about that much.

About 50,000 bot matches and 4,000 simulated players. Method and assumptions: README.md. ± is the 95% range.

```

## Population duels: 9600 matches
round length s 37.4  match fight time s 89.4  rounds 2.39  timeouts/round % 0.46

## Win rate by level gap
-3  18.7% ±3.4 (n=508)
-2  27.0% ±3.2 (n=726)
-1  40.0% ±3.2 (n=925)
+0  50.0% ±0.8 (n=14882)
+1  60.0% ±3.2 (n=925)
+2  73.0% ±3.2 (n=726)
+3  81.3% ±3.4 (n=508)

## What a player does per minute of fighting, by level
lvl     skills skillHits     swaps    energy       low   escapes   perfect  defended   blocked guardbrea      ults   ultHits reactions  locked%  avgBestCombo dmg
  1      12.36      6.70      0.32    175.45      0.00      0.13      0.52      0.16      0.41      0.04      0.86      0.64      7.88   22.3  4.9 30  round 45s
  2      13.36      7.58      0.97    196.77      0.00      0.39      0.77      0.20      0.63      0.05      1.00      0.71      8.73   24.3  5.4 32  round 41s
  3      14.00      8.10      1.61    214.97      0.02      0.99      1.15      0.25      0.80      0.06      1.08      0.79      9.21   26.2  5.8 33  round 38s
  4      14.71      8.58      2.43    236.01      0.08      1.52      1.45      0.29      0.99      0.08      1.16      0.85      9.81   26.7  6.2 34  round 36s
  5      15.57      8.86      3.36    262.03      0.18      1.86      1.93      0.32      1.23      0.09      1.20      0.89     10.52   27.3  6.5 34  round 35s
  6      15.87      8.83      3.78    273.08      0.27      2.11      2.31      0.38      1.29      0.10      1.21      0.92     10.76   27.5  6.6 34  round 35s
  7      16.54      9.06      4.60    295.05      0.44      2.37      2.56      0.42      1.63      0.08      1.25      0.95     10.90   27.8  7.0 35  round 34s
  8      16.63      8.90      4.71    298.20      0.55      2.53      2.94      0.45      1.80      0.10      1.27      0.96     11.21   27.6  7.2 36  round 34s

## Skill win rate at equal level (level 6+ after |)
EmberRush      58.7% ±1.6 (n=3606) |  57.6% ±2.6 (n=1382)   hit/cast 0.67 dmg/cast 6.2 casts/owner-match 7.89
Skystep        58.1% ±1.6 (n=3631) |  59.5% ±2.6 (n=1378)   hit/cast 0.74 dmg/cast 3.5 casts/owner-match 8.65
Slipstream     57.3% ±1.6 (n=3542) |  57.8% ±2.6 (n=1381)   hit/cast 0.75 dmg/cast 3.5 casts/owner-match 7.60
TideWhip       55.8% ±1.6 (n=3598) |  56.7% ±2.7 (n=1337)   hit/cast 0.66 dmg/cast 4.3 casts/owner-match 9.26
Crescent       54.6% ±1.6 (n=3558) |  55.2% ±2.6 (n=1358)   hit/cast 0.70 dmg/cast 4.6 casts/owner-match 8.72
StoneShot      54.5% ±1.6 (n=3596) |  56.4% ±2.6 (n=1435)   hit/cast 0.60 dmg/cast 5.0 casts/owner-match 9.31
CinderKick     52.5% ±1.6 (n=3549) |  54.6% ±2.6 (n=1380)   hit/cast 0.74 dmg/cast 5.9 casts/owner-match 4.28
FaultLine      51.8% ±1.6 (n=3563) |  51.6% ±2.6 (n=1388)   hit/cast 0.50 dmg/cast 4.7 casts/owner-match 6.84
GustPalm       49.9% ±1.6 (n=3542) |  51.3% ±2.7 (n=1355)   hit/cast 0.69 dmg/cast 3.7 casts/owner-match 7.18
Pillar         49.8% ±1.6 (n=3557) |  50.0% ±2.7 (n=1321)   hit/cast 0.47 dmg/cast 3.8 casts/owner-match 5.56
Geyser         47.4% ±1.6 (n=3576) |  45.7% ±2.6 (n=1388)   hit/cast 0.33 dmg/cast 2.9 casts/owner-match 4.71
Bulwark        46.7% ±1.7 (n=3508) |  46.6% ±2.6 (n=1369)   hit/cast 0.70 dmg/cast 3.1 casts/owner-match 4.35
FlareBurst     46.4% ±1.6 (n=3557) |  45.5% ±2.7 (n=1331)   hit/cast 0.49 dmg/cast 4.9 casts/owner-match 5.75
TideShell      46.3% ±1.6 (n=3558) |  47.0% ±2.7 (n=1336)   hit/cast 0.42 dmg/cast 0.0 casts/owner-match 1.87
Quake          45.8% ±1.6 (n=3568) |  43.3% ±2.6 (n=1344)   hit/cast 0.36 dmg/cast 4.8 casts/owner-match 5.32
Undertow       45.8% ±1.6 (n=3633) |  44.1% ±2.6 (n=1365)   hit/cast 0.43 dmg/cast 5.1 casts/owner-match 5.28
Backdraft      45.2% ±1.6 (n=3557) |  46.0% ±2.6 (n=1361)   hit/cast 0.45 dmg/cast 3.0 casts/owner-match 1.87
CometDrive     45.0% ±1.6 (n=3594) |  43.3% ±2.6 (n=1384)   hit/cast 0.39 dmg/cast 4.9 casts/owner-match 6.10
Downburst      44.7% ±1.6 (n=3530) |  43.1% ±2.6 (n=1363)   hit/cast 0.49 dmg/cast 4.9 casts/owner-match 5.59
Deflect        43.3% ±1.6 (n=3529) |  44.1% ±2.6 (n=1350)   hit/cast 0.37 dmg/cast 0.0 casts/owner-match 1.88

## Ultimates
Upheaval       53.3% ±2.2 (n=2025) |    hit/cast 0.84 dmg/cast 23.1 casts/owner-match 1.34
Leviathan      53.0% ±2.2 (n=2016) |    hit/cast 0.79 dmg/cast 22.8 casts/owner-match 1.35
Colossus       52.9% ±2.2 (n=1973) |    hit/cast 0.81 dmg/cast 22.4 casts/owner-match 1.37
Sunfall        52.7% ±2.2 (n=2030) |    hit/cast 0.77 dmg/cast 22.4 casts/owner-match 1.29
GreatWave      51.3% ±2.2 (n=1969) |    hit/cast 0.80 dmg/cast 21.3 casts/owner-match 1.40
Inferno        50.0% ±2.2 (n=1974) |    hit/cast 0.76 dmg/cast 20.6 casts/owner-match 1.41
StormEye       49.7% ±2.2 (n=1981) |    hit/cast 0.81 dmg/cast 22.3 casts/owner-match 1.34
Mountainfall   48.5% ±2.2 (n=1951) |    hit/cast 0.66 dmg/cast 18.9 casts/owner-match 1.12
Abyss          48.2% ±2.2 (n=2024) |    hit/cast 0.73 dmg/cast 19.0 casts/owner-match 1.30
Skybreaker     47.2% ±2.2 (n=1939) |    hit/cast 0.61 dmg/cast 15.7 casts/owner-match 1.39
Firebird       46.8% ±2.2 (n=1959) |    hit/cast 0.59 dmg/cast 15.0 casts/owner-match 1.45
Tempest        46.1% ±2.2 (n=1943) |    hit/cast 0.72 dmg/cast 18.0 casts/owner-match 1.34

## Strikes: hits and damage per swing
Fire hit 0.58  dmg/swing 2.46
Water hit 0.66  dmg/swing 2.01
Earth hit 0.53  dmg/swing 3.00
Air hit 0.64  dmg/swing 1.72
share of damage: strikes 40%  ultimates 16%  skills 45%

## Lead element
Air  50.9% ±1.3 (n=5944)
Fire  49.8% ±1.3 (n=5989)
Water  49.5% ±1.3 (n=5961)
Earth  49.7% ±1.3 (n=5890)

## Style in the population
sniper  51.8% ±2.0 (n=2485)
turtle  33.2% ±1.9 (n=2456)
balanced  54.6% ±1.4 (n=4964)
rusher  60.9% ±1.9 (n=2494)
striker  44.7% ±2.0 (n=2483)

## Two sets against one: sets
all  56.3% ±2.0 (n=2400)  skills landed/min 8.8 vs 7.6; used/min 15.9 vs 13.7
levels 1-2  54.3% ±4.0 (n=600)
levels 3-4  54.7% ±4.0 (n=600)
levels 5-6  59.5% ±3.9 (n=600)
levels 7-8  56.8% ±4.0 (n=600)

## Two sets against one: sets4
all  54.4% ±2.6 (n=1440)  skills landed/min 8.5 vs 7.6; used/min 15.5 vs 13.7
levels 1-2  54.7% ±5.1 (n=360)
levels 3-4  53.9% ±5.1 (n=360)
levels 5-6  55.8% ±5.1 (n=360)
levels 7-8  53.3% ±5.2 (n=360)

## Two sets against one: sets11
all  56.1% ±2.6 (n=1440)  skills landed/min 8.8 vs 7.6; used/min 15.9 vs 13.7
levels 1-2  52.8% ±5.2 (n=360)
levels 3-4  54.2% ±5.1 (n=360)
levels 5-6  59.7% ±5.1 (n=360)
levels 7-8  57.8% ±5.1 (n=360)

## Against random sets: basic
Water        49.3% ±3.7 (n=720)   by level {2: '48%', 4: '39%', 6: '53%', 8: '57%'}
Earth        64.2% ±3.5 (n=720)   by level {2: '55%', 4: '62%', 6: '72%', 8: '68%'}
Air          53.6% ±3.6 (n=720)   by level {2: '44%', 4: '50%', 6: '61%', 8: '59%'}
Fire         56.9% ±3.6 (n=720)   by level {2: '66%', 4: '50%', 6: '58%', 8: '53%'}

## Against random sets: theme
defend       15.7% ±2.9 (n=600)   by level {2: '15%', 4: '11%', 6: '19%', 8: '17%'}
ranged       69.2% ±3.7 (n=600)   by level {2: '59%', 4: '72%', 6: '75%', 8: '71%'}
launch       58.0% ±3.9 (n=600)   by level {2: '54%', 4: '59%', 6: '63%', 8: '55%'}
rush         82.8% ±3.0 (n=600)   by level {2: '83%', 4: '85%', 6: '87%', 8: '76%'}
guardbreak   25.0% ±3.5 (n=600)   by level {2: '37%', 4: '24%', 6: '23%', 8: '16%'}

## elements (row beats column %)
             Water     Fire    Earth      Air       all   timeouts
Water            -       49       31       49    42.9% ±3.6 (n=720)  0.0%
Fire            51        -       40       58    50.0% ±3.7 (n=720)  0.0%
Earth           69       60        -       66    64.7% ±3.5 (n=720)  0.0%
Air             51       42       34        -    42.4% ±3.6 (n=720)  0.0%

## styles (row beats column %)
            rusher balanced   turtle   sniper  striker       all   timeouts
rusher           -       62       77       65       61    66.2% ±3.0 (n=960)  0.0%
balanced        38        -       74       66       57    58.9% ±3.1 (n=960)  0.0%
turtle          23       26        -       58       33    35.0% ±3.0 (n=960)  0.4%
sniper          35       34       42        -       61    43.0% ±3.1 (n=960)  0.6%
striker         39       43       67       39        -    46.9% ±3.2 (n=960)  0.2%

## lead (row beats column %)
             Water     Fire    Earth      Air       all   timeouts
Water            -       47       24       29    33.3% ±3.4 (n=720)  0.0%
Fire            53        -       24       39    38.6% ±3.6 (n=720)  0.0%
Earth           76       76        -       65    72.5% ±3.3 (n=720)  0.0%
Air             71       61       35        -    55.6% ±3.6 (n=720)  0.0%

## ladder (row beats column %)
                 2        1        3        4        5        6        7        8       all   timeouts
2                -       65       23       26       12        9        4        4    20.3% ±3.9 (n=399)  0.0%
1               35        -       18        4        7        2        0        0     9.3% ±2.8 (n=399)  0.0%
3               77       82        -       39       21       14        2        9    35.3% ±4.7 (n=394)  0.0%
4               74       96       61        -       32       20       20       14    45.4% ±4.9 (n=394)  0.0%
5               88       93       79       68        -       39       25       14    58.1% ±4.9 (n=394)  0.0%
6               91       98       86       80       61        -       43       16    68.0% ±4.6 (n=394)  0.0%
7               96      100       98       80       75       57        -       30    76.9% ±4.2 (n=394)  0.0%
8               96      100       91       86       86       84       70        -    87.6% ±3.3 (n=394)  0.0%

## Teams
team2     matches 960 round 43s timeouts 0.4%  team with first KO wins round 86%  time spent watching 11%  unable to act 23%  biggest combo dmg avg 46 p99 60 longest combo 8.6s
team2old  matches 480 round 39s timeouts 0.4%  team with first KO wins round 89%  time spent watching 10%  unable to act 23%  biggest combo dmg avg 39 p99 55 longest combo 7.7s
team3     matches 720 round 46s timeouts 0.3%  team with first KO wins round 82%  time spent watching 16%  unable to act 21%  biggest combo dmg avg 50 p99 60 longest combo 8.1s
team3old  matches 480 round 40s timeouts 0.0%  team with first KO wins round 86%  time spent watching 16%  unable to act 21%  biggest combo dmg avg 40 p99 54 longest combo 7.3s

## Brawl
all levels in one server 36 rounds
  levels 1-2  KOs 6.3 deaths 8.5 points 24.7  KO'd by a group 80%  unable to act 27%  no KO 2%  Essence 231 capped 80%
  levels 3-4  KOs 7.3 deaths 8.3 points 27.2  KO'd by a group 81%  unable to act 26%  no KO 2%  Essence 237 capped 90%
  levels 5-6  KOs 8.7 deaths 7.3 points 29.1  KO'd by a group 81%  unable to act 24%  no KO 0%  Essence 238 capped 92%
  levels 7-8  KOs 9.4 deaths 6.9 points 31.2  KO'd by a group 80%  unable to act 23%  no KO 0%  Essence 237 capped 94%
similar levels together 36 rounds
  levels 1-2  KOs 5.8 deaths 6.2 points 20.4  KO'd by a group 78%  unable to act 22%  no KO 4%  Essence 230 capped 78%
  levels 3-4  KOs 7.7 deaths 7.5 points 26.4  KO'd by a group 80%  unable to act 24%  no KO 3%  Essence 234 capped 88%
  levels 5-6  KOs 7.7 deaths 7.9 points 27.0  KO'd by a group 77%  unable to act 25%  no KO 1%  Essence 232 capped 84%
  levels 7-8  KOs 7.9 deaths 7.5 points 26.6  KO'd by a group 77%  unable to act 23%  no KO 2%  Essence 236 capped 92%

## Quick match against open spots
quick: 2400 duels, one-sided 20%, level gap of 3 or more 0%, beginners (level 1-2) win  45.7% ±2.7 (n=1299), beginners crushed 11%, experts (6+) win  53.0% ±4.2 (n=542), one-set player against two-set   0.0% ±0.0 (n=0)
open: 2400 duels, one-sided 30%, level gap of 3 or more 29%, beginners (level 1-2) win  25.8% ±2.3 (n=1336), beginners crushed 30%, experts (6+) win  76.3% ±3.5 (n=579), one-set player against two-set  31.4% ±2.6 (n=1187)
quick2: 960 2v2 matches, one-sided 10%
open2: 960 2v2 matches, one-sided 16%

## Fights shorter than a minute (sum of all rounds)
pop    under 45 s 0%  under 60 s 13%  under 30 s 0.0%   middle 84 s
quick  under 45 s 0%  under 60 s 10%  under 30 s 0.0%   middle 87 s
open   under 45 s 1%  under 60 s 16%  under 30 s 0.0%   middle 81 s

# Tried fixes (r1: Ember Rush 0.35 s windup; r2: also slower Slipstream and Skystep; pg: longer perfect-guard stagger; e1: Earth strikes weaker, Water stronger; f: all together; en3: energy refill 3)

e1@elements  round 34 s
  Water 53±5  Earth 53±5  Fire 48±5  Air 46±5

e1@lead  round 37 s
  Water 57±5  Air 57±5  Earth 51±5  Fire 35±5

en3@sets  round 34 s
  2v1 52±3

f@basic  round 36 s
  Earth 59±7  Water 58±7  Air 48±7  Fire 47±7

f@elements  round 35 s
  Earth 61±6  Water 51±6  Air 45±6  Fire 43±6

f@lead  round 38 s
  Air 55±6  Earth 53±6  Water 52±6  Fire 40±6

f@pop  round 39 s
  TideWhip 57±3  Slipstream 56±3  StoneShot 56±3  Crescent 55±3  Skystep 55±3  CinderKick 53±3  EmberRush 52±3  GustPalm 52±3  FaultLine 51±3  Pillar 49±3  Downburst 49±3  Geyser 48±3  FlareBurst 48±3  Undertow 47±3  CometDrive 47±3  Bulwark 46±3  TideShell 45±3  Quake 45±3  Deflect 44±3  Backdraft 44±3

f@sets  round 35 s
  2v1 56±3

f@styles  round 40 s
  rusher 66±6  striker 55±6  balanced 55±6  sniper 43±6  turtle 31±6

f@theme  round 34 s
  ranged 74±7  rush 66±7  launch 62±8  guardbreak 41±8  defend 22±6

pg@styles  round 38 s
  rusher 62±5  balanced 57±5  sniper 49±5  striker 43±5  turtle 39±5

r1@theme  round 34 s
  rush 80±5  ranged 74±5  launch 65±5  guardbreak 30±5  defend 16±4

r2@theme  round 34 s
  ranged 76±5  rush 68±5  launch 68±5  guardbreak 30±5  defend 17±4

# Combo search (helpers 1 = two attackers; old = the game's current code)
helpers 0  goal time   escape false  locked 10.0 s  damage 54  (860 tried)  Undertow+Pilla
helpers 0  goal time   escape true   locked 7.0 s  damage 60  (860 tried)  Bulwark+Downbur
helpers 0  goal damage escape false  locked 7.2 s  damage 60  (860 tried)  Slipstream+Skys
helpers 0  goal damage escape true   locked 5.8 s  damage 60  (860 tried)  CinderKick+Gust
helpers 0  goal time   escape false  locked 9.5 s  damage 60  (860 tried)  CinderKick+Slip
helpers 0  goal time   escape true   locked 8.5 s  damage 55  (860 tried)  Downburst+GustP
helpers 0  goal damage escape false  locked 6.4 s  damage 60  (860 tried)  Skystep+Underto
helpers 0  goal damage escape true   locked 5.4 s  damage 60  (860 tried)  Undertow+CometD
helpers 1  goal time   escape false  locked 10.2 s  damage 57  (860 tried)  TideShell+Flar
helpers 1  goal time   escape true   locked 8.4 s  damage 46  (860 tried)  Geyser+Backdraf
helpers 1  goal damage escape false  locked 6.0 s  damage 60  (860 tried)  CinderKick+Come
helpers 1  goal damage escape true   locked 5.8 s  damage 65  (860 tried)  Pillar+Skystep+
helpers 1  goal time   escape false  locked 11.0 s  damage 50  (860 tried)  EmberRush+Pill
helpers 1  goal time   escape true   locked 9.4 s  damage 50  (860 tried)  CinderKick+Ston
helpers 1  goal damage escape false  locked 7.2 s  damage 60  (860 tried)  Skystep+Backdra
helpers 1  goal damage escape true   locked 6.8 s  damage 60  (860 tried)  GustPalm+TideWh
helpers 1  goal time   escape false  locked 11.0 s  damage 155  (860 tried)  Geyser+Skyste
helpers 1  goal time   escape true   locked 10.3 s  damage 127  (860 tried)  StoneShot+Gus
helpers 1  goal damage escape false  locked 10.7 s  damage 174  (860 tried)  EmberRush+Dow
helpers 1  goal damage escape true   locked 8.7 s  damage 152  (860 tried)  Downburst+Skys
helpers 1  goal time   escape false  locked 12.2 s  damage 162  (860 tried)  EmberRush+Cin
helpers 1  goal time   escape true   locked 11.1 s  damage 120  (860 tried)  Slipstream+Cr
helpers 1  goal damage escape false  locked 9.5 s  damage 166  (860 tried)  TideWhip+Fault
helpers 1  goal damage escape true   locked 8.7 s  damage 141  (860 tried)  GustPalm+TideW

# Guardian Fights

attacks that threaten everyone: 30%  (Guardian health found: 1943)
players  1st try  5th try  10th try  minutes  | Legend 10th try  Legend 25th try
      1       7%      73%       94%      5.1  |      24%            39%
      2       2%      65%       92%      4.5  |       1%             5%
      3      19%      94%      100%      4.1  |       5%            14%
      4      20%      97%      100%      3.9  |       7%            20%

attacks that threaten everyone: 60%  (Guardian health found: 1961)
players  1st try  5th try  10th try  minutes  | Legend 10th try  Legend 25th try
      1       7%      73%       93%      5.2  |      22%            37%
      2       0%      32%       74%      4.6  |       0%             1%
      3       1%      64%       94%      4.2  |       0%             2%
      4       0%      65%       97%      4.1  |       0%             2%

attacks that threaten everyone: 100%  (Guardian health found: 1971)
players  1st try  5th try  10th try  minutes  | Legend 10th try  Legend 25th try
      1       6%      71%       95%      5.2  |      19%            38%
      2       0%      13%       51%      4.6  |       0%             0%
      3       0%      35%       83%      4.4  |       0%             1%
      4       0%      41%       91%      4.2  |       0%             0%

solo by skill level, tries until first clear (median, 200 = never)
1 20 90th percentile 39
2 10 90th percentile 14
3 6 90th percentile 9
4 4 90th percentile 6
5 3 90th percentile 4
6 2 90th percentile 3
7 1 90th percentile 2
8 1 90th percentile 1

other scalings, average players: 1st try / 10th try for 1, 2, 3, 4 players
plan                                       shared 30% 7%/94%  2%/92%  19%/100%  20%/100%
plan                                       shared 60% 7%/93%  0%/74%  1%/94%  0%/97%
1 KO each                                  shared 30% 7%/94%  0%/9%  0%/54%  0%/65%
1 KO each                                  shared 60% 7%/93%  0%/3%  0%/19%  0%/15%
1 KO, 1/1/2 revives                        shared 30% 7%/94%  0%/9%  0%/25%  0%/33%
1 KO, 1/1/2 revives                        shared 60% 7%/93%  0%/3%  0%/4%  0%/4%
1 KO, 1/2/3 revives, health 180/260/340    shared 30% 7%/94%  0%/6%  0%/27%  0%/25%
1 KO, 1/2/3 revives, health 180/260/340    shared 60% 7%/93%  0%/1%  0%/5%  0%/2%
1 KO, 1/2/3 revives, health 180/250/310    shared 30% 7%/94%  0%/6%  0%/33%  0%/44%
1 KO, 1/2/3 revives, health 180/250/310    shared 60% 7%/93%  0%/1%  0%/7%  0%/6%
1 KO, 2/3/4 revives, health 190/280/370    shared 30% 7%/94%  0%/5%  0%/30%  0%/26%
1 KO, 2/3/4 revives, health 190/280/370    shared 60% 7%/93%  0%/1%  0%/6%  0%/2%

# Currency and progress
## Essence an hour by activity (average player, level 4)
Duel, half won: 2.7 min a match, 2642
Duel, losing on purpose: 2.0 min, 2400
Versus PC at own level: 2.5 min, 1745;  losing on purpose 1646
team2: 3.0 min, 2418
team3: 3.1 min, 2325
Brawl: 1679, 94% of rounds hit the limit
Guardian repeat clears: 1263;  a failed attempt: 0
Duel, half won, VIP + friend + Double Essence: 6974
Two friends trading wins, as fast as possible: 1.5 min a battle, 4909 each
Two friends trading wins, stretched to one minute: 1.7 min a battle, 4154 each

## Hours until every skill, ultimate, element and set is owned
story first          30 min/day: all owned at 16 / 19 / 21 h (fast/middle/slow) = 37 days | 2nd element 2.4 h, 2nd set 2.4 h, 4th element 8.8 h | story done 9.4 h | longest wait with nothing new 2.0 h, starting at 5 h
     Essence from: matches 45%, story 35%, daily quests 18%, Guardian first clears 2%, group 0%; 49197 each, 2631 an hour
story first          90 min/day: all owned at 18 / 20 / 23 h (fast/middle/slow) = 14 days | 2nd element 2.4 h, 2nd set 2.4 h, 4th element 8.8 h | story done 9.5 h | longest wait with nothing new 2.2 h, starting at 6 h
     Essence from: matches 53%, story 35%, daily quests 9%, Guardian first clears 2%, group 0%; 49186 each, 2388 an hour
a bit of everything  30 min/day: all owned at 15 / 18 / 21 h (fast/middle/slow) = 36 days | 2nd element 2.9 h, 2nd set 2.9 h, 4th element 10.0 h | story done 10.7 h | longest wait with nothing new 2.0 h, starting at 2 h
     Essence from: story 35%, matches 35%, daily quests 19%, Guardian first clears 12%, group 0%; 49307 each, 2727 an hour
a bit of everything  90 min/day: all owned at 16 / 19 / 23 h (fast/middle/slow) = 13 days | 2nd element 2.9 h, 2nd set 2.9 h, 4th element 9.9 h | story done 10.6 h | longest wait with nothing new 2.2 h, starting at 7 h
     Essence from: matches 40%, story 35%, Guardian first clears 14%, daily quests 11%, group 0%; 49349 each, 2523 an hour
battles only         30 min/day: all owned at 38 / 39 / 40 h (fast/middle/slow) = 77 days | 2nd element 3.0 h, 2nd set 1.8 h, 4th element 15.1 h | story done never | longest wait with nothing new 7.4 h, starting at 8 h
     Essence from: matches 77%, daily quests 23%, group 0%; 105169 each, 2721 an hour
battles only         90 min/day: all owned at 44 / 45 / 46 h (fast/middle/slow) = 30 days | 2nd element 3.5 h, 2nd set 2.1 h, 4th element 17.9 h | story done never | longest wait with nothing new 8.6 h, starting at 9 h
     Essence from: matches 89%, daily quests 10%, group 0%; 105155 each, 2335 an hour
Guardian hunter      30 min/day: all owned at 17 / 26 / 34 h (fast/middle/slow) = 52 days | 2nd element 3.6 h, 2nd set 3.6 h, 4th element 16.1 h | story done 17.0 h | longest wait with nothing new 4.2 h, starting at 18 h
     Essence from: story 34%, Guardian first clears 29%, daily quests 19%, matches 17%, Guardian repeats 0%, group 0%; 49688 each, 1942 an hour
Guardian hunter      90 min/day: all owned at 18 / 29 / 41 h (fast/middle/slow) = 19 days | 2nd element 3.6 h, 2nd set 3.6 h, 4th element 16.8 h | story done 17.7 h | longest wait with nothing new 4.9 h, starting at 19 h
     Essence from: story 35%, Guardian first clears 32%, matches 20%, daily quests 13%, Guardian repeats 0%, group 0%; 49655 each, 1678 an hour

## Daily quests finished on the day they were given
KOs in Brawl           newcomer  31%  regular  14%  veteran   -
combo hits             newcomer  56%  regular  46%  veteran  19%
defensive stops        newcomer  26%  regular  17%  veteran  38%
guardian               newcomer  50%  regular  53%  veteran  13%
land element skills    newcomer  60%  regular  43%  veteran  77%
land ultimates         newcomer  68%  regular  55%  veteran  92%
new mode               newcomer  60%  regular  69%  veteran  98%
perfect guards         newcomer  56%  regular  49%  veteran  93%
play matches           newcomer  54%  regular  50%  veteran  95%
reactions              newcomer  64%  regular  63%  veteran  97%
story chapter          newcomer  97%  regular  96%  veteran   -
win a round            newcomer  64%  regular  69%  veteran  97%
win matches            newcomer  59%  regular  39%  veteran  65%
win with both sets     newcomer  64%  regular  51%  veteran  88%

# Same, with a 4-minute match
## Essence an hour by activity (average player, level 4)
Duel, half won: 4.0 min a match, 1800
Duel, losing on purpose: 4.0 min, 1200
Versus PC at own level: 3.8 min, 1152;  losing on purpose 768
team2: 4.0 min, 1800
team3: 4.0 min, 1800
Brawl: 1679, 94% of rounds hit the limit
Guardian repeat clears: 1263;  a failed attempt: 0
Duel, half won, VIP + friend + Double Essence: 4752
Two friends trading wins, as fast as possible: 1.3 min a battle, 5400 each
Two friends trading wins, stretched to one minute: 1.7 min a battle, 4154 each

## Hours until every skill, ultimate, element and set is owned
story first          30 min/day: all owned at 18 / 21 / 23 h (fast/middle/slow) = 41 days | 2nd element 2.4 h, 2nd set 2.4 h, 4th element 9.1 h | story done 9.8 h | longest wait with nothing new 2.1 h, starting at 12 h
story first          90 min/day: all owned at 20 / 23 / 26 h (fast/middle/slow) = 15 days | 2nd element 2.3 h, 2nd set 2.3 h, 4th element 9.2 h | story done 9.8 h | longest wait with nothing new 2.4 h, starting at 15 h
a bit of everything  30 min/day: all owned at 16 / 20 / 23 h (fast/middle/slow) = 40 days | 2nd element 3.1 h, 2nd set 3.1 h, 4th element 10.7 h | story done 11.5 h | longest wait with nothing new 2.2 h, starting at 6 h
a bit of everything  90 min/day: all owned at 18 / 22 / 25 h (fast/middle/slow) = 14 days | 2nd element 3.1 h, 2nd set 3.1 h, 4th element 10.6 h | story done 11.3 h | longest wait with nothing new 2.5 h, starting at 14 h
battles only         30 min/day: all owned at 45 / 46 / 47 h (fast/middle/slow) = 92 days | 2nd element 3.6 h, 2nd set 2.1 h, 4th element 17.8 h | story done never | longest wait with nothing new 8.8 h, starting at 9 h
battles only         90 min/day: all owned at 54 / 55 / 55 h (fast/middle/slow) = 36 days | 2nd element 4.2 h, 2nd set 2.6 h, 4th element 21.1 h | story done never | longest wait with nothing new 10.4 h, starting at 11 h
Guardian hunter      30 min/day: all owned at 18 / 26 / 35 h (fast/middle/slow) = 52 days | 2nd element 3.7 h, 2nd set 3.7 h, 4th element 16.7 h | story done 17.6 h | longest wait with nothing new 4.4 h, starting at 19 h
Guardian hunter      90 min/day: all owned at 18 / 29 / 42 h (fast/middle/slow) = 19 days | 2nd element 3.7 h, 2nd set 3.7 h, 4th element 17.3 h | story done 18.2 h | longest wait with nothing new 4.9 h, starting at 21 h

## Daily quests finished on the day they were given
KOs in Brawl           newcomer  35%  regular 100%  veteran   -
combo hits             newcomer  56%  regular  46%  veteran  16%
defensive stops        newcomer  25%  regular  15%  veteran  31%
guardian               newcomer  49%  regular  50%  veteran  11%
land element skills    newcomer  61%  regular  44%  veteran  62%
land ultimates         newcomer  68%  regular  55%  veteran  89%
new mode               newcomer  61%  regular  70%  veteran  97%
perfect guards         newcomer  58%  regular  49%  veteran  91%
play matches           newcomer  55%  regular  51%  veteran  95%
reactions              newcomer  68%  regular  65%  veteran  97%
story chapter          newcomer  96%  regular  96%  veteran   -
win a round            newcomer  65%  regular  69%  veteran  97%
win matches            newcomer  60%  regular  38%  veteran  58%
win with both sets     newcomer  63%  regular  51%  veteran  86%

# Same, with elements at 3,000 / 6,000 / 10,000
## Hours until every skill, ultimate, element and set is owned
story first          30 min/day: all owned at 16 / 19 / 21 h (fast/middle/slow) = 37 days | 2nd element 2.4 h, 2nd set 2.4 h, 4th element 8.7 h | story done 9.4 h | longest wait with nothing new 2.0 h, starting at 5 h
story first          90 min/day: all owned at 18 / 21 / 23 h (fast/middle/slow) = 14 days | 2nd element 2.4 h, 2nd set 2.4 h, 4th element 8.9 h | story done 9.5 h | longest wait with nothing new 2.2 h, starting at 7 h
a bit of everything  30 min/day: all owned at 15 / 18 / 21 h (fast/middle/slow) = 37 days | 2nd element 3.0 h, 2nd set 3.0 h, 4th element 10.2 h | story done 10.9 h | longest wait with nothing new 2.1 h, starting at 2 h
a bit of everything  90 min/day: all owned at 17 / 19 / 23 h (fast/middle/slow) = 13 days | 2nd element 2.8 h, 2nd set 2.8 h, 4th element 9.9 h | story done 10.6 h | longest wait with nothing new 2.2 h, starting at 7 h
battles only         30 min/day: all owned at 33 / 33 / 34 h (fast/middle/slow) = 67 days | 2nd element 3.0 h, 2nd set 1.8 h, 4th element 9.8 h | story done never | longest wait with nothing new 3.7 h, starting at 6 h
battles only         90 min/day: all owned at 38 / 39 / 40 h (fast/middle/slow) = 26 days | 2nd element 3.5 h, 2nd set 2.1 h, 4th element 11.1 h | story done never | longest wait with nothing new 4.3 h, starting at 7 h
Guardian hunter      30 min/day: all owned at 17 / 26 / 33 h (fast/middle/slow) = 51 days | 2nd element 3.6 h, 2nd set 3.6 h, 4th element 15.9 h | story done 16.8 h | longest wait with nothing new 4.1 h, starting at 18 h
Guardian hunter      90 min/day: all owned at 18 / 29 / 40 h (fast/middle/slow) = 19 days | 2nd element 3.6 h, 2nd set 3.6 h, 4th element 17.1 h | story done 18.1 h | longest wait with nothing new 4.7 h, starting at 19 h

## Daily quests finished on the day they were given

# Meeting real players
online  Duel: real opponents+mates / nobody real / wait  2v2: real opponents+mates / nobody real / wait  3v3: real opponents+mates / nobody real / wait   people in Brawl
    10    23% /  77% / 16.9s        9% /  74% / 19.1s        4% /  82% / 19.1s       4 for 1 server(s) of 12
    30    53% /  47% / 13.0s       13% /  69% / 18.4s        7% /  69% / 18.3s       10 for 1 server(s) of 12
   100    81% /  19% /  8.7s       35% /  30% / 15.9s       19% /  36% / 16.5s       33 for 3 server(s) of 12
   300    97% /   3% /  4.8s       70% /   7% / 11.7s       42% /  10% / 13.7s       100 for 8 server(s) of 12
  1000   100% /   0% /  2.2s       96% /   0% /  7.1s       82% /   1% /  9.6s       334 for 28 server(s) of 12
```
