# Results with all fixes together, 26 Dec 2026

About 26,000 bot matches with `final.rules`, plus fights between all 1,140 possible sets and 4,000 simulated players. ± is the 95% range. The first run is in RESULTS-round1.md, with its two errors named at the top.

## What holds
| | First run | Now |
|---|---|---|
| Three rush skills in one set | 83% | 60% ±5 |
| Strongest of all 1,140 sets against random sets | 89% | 68% ±7 |
| Strongest set against the other best sets | 70% | 62% |
| Skills, weakest to strongest | 38 to 64% | 43 to 58% |
| Combo with two attackers | 174 damage in the current code | 65 at most, half of full health |
| Losing on purpose, Essence an hour | 2,400 | 1,200 |
| Friends trading wins | no limit | at most 600 a day |
| Brawl rounds at the pay limit | 78 to 94% | 14 to 61% by level |
| Battles-only player owns everything | 39 to 45 h | 32 to 38 h |
| Longest wait with nothing new, battles only | 7.4 to 8.6 h | 3.6 to 4.2 h |

The 89%, 70% and 38 to 64% come from the same all-sets test with the old numbers and the smarter bots.

## What still fails or is on the edge
- Air's starter skills win 42% ±4 against random sets; the target is 45%. Beginners do worst with them (25% at level 2), experts well (61% at level 8).
- Long-range play wins 38% head to head. Three defensive skills in one set win 27.5%.
- Careful play wins 45% of mixed fights, constant attacking 54%. The longer stagger did not move this much: most of the change from the first run is the bots learning to hit back.
- Two sets beat one 55.1% ±1.7; the target is under 55.
- Longest time without control is 10.9 s, ultimate scene included. The plan's 6.5 s limit counts only the combo.
- Energy at 3 a second does not limit anyone: 0.0% of time waiting with one set. Cooldowns are the real limit.
- Early tries at Legend are about equally hard for every team size (5, 8, 11, 9%). At 60% shared attacks the help from more players nearly disappears.
- Duel pays about 2,670 an hour at 2.7 minutes a match, above the plan's 2,500. At the plan's 4 minutes it is 1,800.
- Stopping attacks with a defensive skill takes 3, 5 and 9 matches for new, regular and veteran players, too long for a daily quest. Set it to 1 for everyone.

## Guardian numbers tested
| Players | Challenger and Champion health | Legend health | Health per player | Knock-outs each (Legend) | Shared revives (Legend) |
|---|---|---|---|---|---|
| 1 | 100% | 100% | 100% | 3 (2) | 0 |
| 2 | 125% | 95% | 85% | 2 (1) | 2 (2) |
| 3 | 195% | 170% | 78% | 2 (1) | 3 (3) |
| 4 | 235% | 215% | 75% | 2 (1) | 4 (4) |

At most half of a Guardian's ordinary attacks may threaten everyone at once. A revive is assumed to give back half health.

# Raw tables

```

## Population duels: 6400 matches
round length s 35.5  match fight time s 86.7  rounds 2.44  timeouts/round % 0.58

## Win rate by level gap
-3  15.3% ±3.8 (n=339)
-2  21.9% ±3.6 (n=503)
-1  31.3% ±3.7 (n=616)
+0  50.0% ±1.0 (n=9884)
+1  68.7% ±3.7 (n=616)
+2  78.1% ±3.6 (n=503)
+3  84.7% ±3.8 (n=339)

## What a player does per minute of fighting, by level
lvl     skills skillHits     swaps    energy       low   waiting   escapes   perfect  defended   blocked guardbrea      ults   ultHits reactions  locked%  avgBestCombo dmg
  1      10.99      6.10      0.33    163.37      0.23      0.14      0.17      0.63      0.18      0.47      0.04      0.92      0.66      7.63   24.5  5.3 31  round 44s
  2      11.98      6.83      0.87    183.74      0.51      0.30      0.45      0.98      0.24      0.68      0.06      1.07      0.79      8.61   27.0  6.0 33  round 39s
  3      12.71      7.51      1.52    203.90      0.92      0.54      1.20      1.08      0.26      0.68      0.07      1.20      0.88      9.21   29.4  6.5 33  round 36s
  4      13.26      7.98      1.98    218.03      1.61      0.92      1.80      1.22      0.26      0.78      0.07      1.28      0.93     10.08   30.4  7.0 35  round 34s
  5      13.75      8.26      2.66    236.11      2.53      1.48      2.17      1.34      0.28      0.80      0.07      1.36      0.99     10.52   31.0  7.2 35  round 33s
  6      14.16      8.21      2.88    246.82      2.89      1.66      2.44      1.70      0.30      0.84      0.06      1.37      0.98     10.97   31.8  7.3 34  round 33s
  7      14.59      8.26      3.30    258.18      3.69      2.16      2.69      1.97      0.32      1.05      0.07      1.39      1.02     11.04   31.8  7.5 35  round 33s
  8      14.54      8.20      3.48    260.50      3.91      2.34      2.84      2.22      0.32      1.09      0.08      1.41      1.03     11.37   31.8  7.7 35  round 32s

## Skill win rate at equal level (level 6+ after |)
TideWhip       54.7% ±2.0 (n=2380) |  56.9% ±3.3 (n=891)   hit/cast 0.68 dmg/cast 2.8 casts/owner-match 5.68
Slipstream     54.6% ±2.0 (n=2346) |  56.0% ±3.2 (n=910)   hit/cast 0.78 dmg/cast 2.2 casts/owner-match 5.70
CometDrive     52.2% ±2.0 (n=2400) |  51.1% ±3.3 (n=906)   hit/cast 0.53 dmg/cast 7.9 casts/owner-match 6.60
Crescent       52.1% ±2.0 (n=2383) |  51.2% ±3.3 (n=886)   hit/cast 0.71 dmg/cast 3.3 casts/owner-match 5.79
Skystep        51.9% ±2.0 (n=2426) |  52.9% ±3.3 (n=906)   hit/cast 0.75 dmg/cast 2.8 casts/owner-match 5.99
GustPalm       51.4% ±2.0 (n=2388) |  51.9% ±3.3 (n=900)   hit/cast 0.71 dmg/cast 3.5 casts/owner-match 6.01
StoneShot      51.3% ±2.0 (n=2405) |  52.7% ±3.2 (n=960)   hit/cast 0.63 dmg/cast 3.5 casts/owner-match 6.76
EmberRush      50.8% ±2.0 (n=2418) |  47.2% ±3.2 (n=917)   hit/cast 0.54 dmg/cast 4.0 casts/owner-match 6.38
Undertow       50.5% ±2.0 (n=2417) |  48.2% ±3.3 (n=906)   hit/cast 0.52 dmg/cast 7.4 casts/owner-match 5.97
FlareBurst     50.3% ±2.0 (n=2332) |  49.9% ±3.3 (n=862)   hit/cast 0.54 dmg/cast 5.8 casts/owner-match 6.14
CinderKick     50.3% ±2.0 (n=2390) |  53.7% ±3.2 (n=927)   hit/cast 0.75 dmg/cast 3.2 casts/owner-match 4.05
Geyser         49.9% ±2.0 (n=2380) |  46.1% ±3.2 (n=927)   hit/cast 0.37 dmg/cast 4.0 casts/owner-match 4.41
FaultLine      49.4% ±2.0 (n=2373) |  50.4% ±3.2 (n=919)   hit/cast 0.53 dmg/cast 4.2 casts/owner-match 5.66
Downburst      49.2% ±2.0 (n=2343) |  49.7% ±3.2 (n=910)   hit/cast 0.55 dmg/cast 7.3 casts/owner-match 6.77
Pillar         48.5% ±2.0 (n=2376) |  50.3% ±3.3 (n=867)   hit/cast 0.50 dmg/cast 3.4 casts/owner-match 4.69
Quake          47.8% ±2.0 (n=2384) |  44.3% ±3.3 (n=893)   hit/cast 0.46 dmg/cast 7.2 casts/owner-match 5.75
Bulwark        46.8% ±2.0 (n=2325) |  47.0% ±3.2 (n=921)   hit/cast 0.72 dmg/cast 4.1 casts/owner-match 5.25
TideShell      46.6% ±2.0 (n=2377) |  47.2% ±3.2 (n=910)   hit/cast 0.49 dmg/cast 0.0 casts/owner-match 1.41
Backdraft      46.6% ±2.0 (n=2388) |  46.5% ±3.2 (n=932)   hit/cast 0.47 dmg/cast 3.4 casts/owner-match 1.47
Deflect        45.2% ±2.0 (n=2349) |  46.8% ±3.2 (n=918)   hit/cast 0.44 dmg/cast 0.0 casts/owner-match 1.42

## Ultimates
Upheaval       56.4% ±2.7 (n=1334) |    hit/cast 0.83 dmg/cast 23.4 casts/owner-match 1.45
Leviathan      53.9% ±2.7 (n=1330) |    hit/cast 0.78 dmg/cast 23.0 casts/owner-match 1.46
GreatWave      53.2% ±2.7 (n=1330) |    hit/cast 0.80 dmg/cast 21.6 casts/owner-match 1.50
Colossus       52.9% ±2.7 (n=1332) |    hit/cast 0.78 dmg/cast 22.5 casts/owner-match 1.52
StormEye       51.9% ±2.7 (n=1331) |    hit/cast 0.79 dmg/cast 21.9 casts/owner-match 1.50
Sunfall        51.9% ±2.7 (n=1365) |    hit/cast 0.75 dmg/cast 21.8 casts/owner-match 1.32
Inferno        50.5% ±2.7 (n=1320) |    hit/cast 0.75 dmg/cast 20.7 casts/owner-match 1.50
Abyss          49.0% ±2.7 (n=1360) |    hit/cast 0.69 dmg/cast 18.6 casts/owner-match 1.45
Tempest        47.6% ±2.7 (n=1283) |    hit/cast 0.71 dmg/cast 18.3 casts/owner-match 1.50
Skybreaker     45.5% ±2.7 (n=1290) |    hit/cast 0.59 dmg/cast 16.1 casts/owner-match 1.48
Firebird       44.7% ±2.7 (n=1291) |    hit/cast 0.64 dmg/cast 16.7 casts/owner-match 1.52
Mountainfall   41.9% ±2.7 (n=1294) |    hit/cast 0.56 dmg/cast 15.5 casts/owner-match 1.01

## Strikes: hits and damage per swing
Fire hit 0.59  dmg/swing 2.55
Water hit 0.65  dmg/swing 2.44
Earth hit 0.57  dmg/swing 2.45
Air hit 0.65  dmg/swing 1.76
share of damage: strikes 46%  ultimates 16%  skills 38%

## Lead element
Air  49.8% ±1.6 (n=3942)
Fire  50.7% ±1.6 (n=3992)
Water  51.7% ±1.6 (n=3989)
Earth  47.8% ±1.6 (n=3937)

## Style in the population
sniper  43.6% ±2.4 (n=1664)
turtle  44.6% ±2.4 (n=1627)
balanced  53.1% ±1.7 (n=3299)
rusher  54.0% ±2.4 (n=1652)
striker  51.6% ±2.4 (n=1642)

## Two sets against one: sets
all  55.1% ±1.7 (n=3200)  skills landed/min 8.3 vs 7.2; used/min 14.5 vs 12.5
levels 1-2  52.0% ±3.5 (n=800)
levels 3-4  56.8% ±3.4 (n=800)
levels 5-6  55.9% ±3.4 (n=800)
levels 7-8  55.6% ±3.4 (n=800)

## Two sets against one: sets6
all  56.5% ±2.4 (n=1600)  skills landed/min 8.6 vs 7.2; used/min 15.1 vs 12.5
levels 1-2  51.2% ±4.9 (n=400)
levels 3-4  56.8% ±4.9 (n=400)
levels 5-6  60.0% ±4.8 (n=400)
levels 7-8  58.0% ±4.8 (n=400)

## Against random sets: basic
Water        51.7% ±4.0 (n=600)   by level {2: '53%', 4: '48%', 6: '58%', 8: '48%'}
Earth        52.0% ±4.0 (n=600)   by level {2: '49%', 4: '42%', 6: '53%', 8: '64%'}
Air          42.2% ±4.0 (n=600)   by level {2: '25%', 4: '35%', 6: '49%', 8: '61%'}
Fire         49.0% ±4.0 (n=600)   by level {2: '56%', 4: '47%', 6: '48%', 8: '45%'}

## Against random sets: theme
defend       27.5% ±4.9 (n=320)   by level {2: '25%', 4: '20%', 6: '32%', 8: '32%'}
ranged       52.2% ±5.5 (n=320)   by level {2: '41%', 4: '49%', 6: '58%', 8: '61%'}
launch       55.0% ±5.5 (n=320)   by level {2: '54%', 4: '58%', 6: '54%', 8: '55%'}
rush         60.3% ±5.4 (n=320)   by level {2: '56%', 4: '66%', 6: '60%', 8: '59%'}
guardbreak   54.4% ±5.5 (n=320)   by level {2: '68%', 4: '42%', 6: '65%', 8: '42%'}

## elements (row beats column %)
             Water     Fire    Earth      Air       all   timeouts
Water            -       54       54       56    54.9% ±3.3 (n=900)  0.0%
Fire            46        -       52       52    49.9% ±3.3 (n=900)  0.0%
Earth           46       48        -       58    50.8% ±3.3 (n=900)  0.0%
Air             44       48       42        -    44.4% ±3.2 (n=900)  0.0%

## styles (row beats column %)
            rusher balanced   turtle   sniper  striker       all   timeouts
rusher           -       50       57       63       45    53.8% ±3.1 (n=1024)  0.0%
balanced        50        -       59       67       40    54.1% ±3.1 (n=1024)  0.0%
turtle          43       41        -       66       39    46.9% ±3.1 (n=1024)  0.1%
sniper          37       33       34        -       48    38.1% ±3.0 (n=1024)  0.2%
striker         55       60       61       52        -    57.1% ±3.0 (n=1024)  0.0%

## lead (row beats column %)
             Water     Fire    Earth      Air       all   timeouts
Water            -       63       42       39    47.8% ±4.6 (n=450)  0.0%
Fire            37        -       36       36    36.4% ±4.4 (n=450)  0.0%
Earth           58       64        -       44    55.3% ±4.6 (n=450)  0.0%
Air             61       64       56        -    60.4% ±4.5 (n=450)  0.0%

## ladder (row beats column %)
                 2        1        3        4        5        6        7        8       all   timeouts
2                -       84       24        4        0        8        4        0    17.7% ±5.7 (n=175)  0.0%
1               16        -       12        8        4        4        0        0     6.3% ±3.6 (n=175)  0.0%
3               76       88        -       24       20       12        4        8    33.1% ±7.0 (n=175)  0.0%
4               96       92       76        -       16       12       28        8    46.9% ±7.4 (n=175)  0.0%
5              100       96       80       84        -       40       12        8    60.0% ±7.3 (n=175)  0.0%
6               92       96       88       88       60        -       36       28    69.7% ±6.8 (n=175)  0.0%
7               96      100       96       72       88       64        -       40    79.4% ±6.0 (n=175)  0.0%
8              100      100       92       92       92       72       60        -    86.9% ±5.0 (n=175)  0.0%

## Teams
team2     matches 640 round 41s timeouts 1.4%  team with first KO wins round 83%  time spent watching 11%  unable to act 26%  biggest combo dmg avg 46 p99 60 longest combo 8.2s
team3     matches 480 round 44s timeouts 1.6%  team with first KO wins round 81%  time spent watching 17%  unable to act 23%  biggest combo dmg avg 51 p99 60 longest combo 8.3s

## Brawl
all levels in one server 24 rounds
  levels 1-2  KOs 7.0 deaths 9.6 points 29.0  KO'd by a group 83%  unable to act 30%  no KO 0%  Essence 215 capped 14%
  levels 3-4  KOs 8.8 deaths 9.6 points 32.8  KO'd by a group 83%  unable to act 29%  no KO 1%  Essence 249 capped 32%
  levels 5-6  KOs 9.7 deaths 8.3 points 34.1  KO'd by a group 82%  unable to act 26%  no KO 0%  Essence 252 capped 45%
  levels 7-8  KOs 11.3 deaths 8.5 points 39.0  KO'd by a group 85%  unable to act 25%  no KO 0%  Essence 271 capped 61%
similar levels together 24 rounds
  levels 1-2  KOs 6.4 deaths 6.4 points 22.0  KO'd by a group 74%  unable to act 24%  no KO 1%  Essence 204 capped 14%
  levels 3-4  KOs 9.0 deaths 8.9 points 32.4  KO'd by a group 81%  unable to act 28%  no KO 1%  Essence 243 capped 37%
  levels 5-6  KOs 8.7 deaths 8.7 points 31.8  KO'd by a group 80%  unable to act 27%  no KO 1%  Essence 238 capped 33%
  levels 7-8  KOs 9.5 deaths 9.4 points 34.2  KO'd by a group 85%  unable to act 27%  no KO 0%  Essence 256 capped 46%

## Quick match against open spots
quick: 1600 duels, one-sided 14%, level gap of 3 or more 0%, beginners (level 1-2) win  44.2% ±3.3 (n=860), beginners crushed 13%, experts (6+) win  56.2% ±5.1 (n=361), one-set player against two-set   0.0% ±0.0 (n=0)
open: 1600 duels, one-sided 27%, level gap of 3 or more 30%, beginners (level 1-2) win  21.3% ±2.7 (n=894), beginners crushed 35%, experts (6+) win  83.7% ±3.7 (n=392), one-set player against two-set  27.9% ±3.1 (n=791)
quick2: 480 2v2 matches, one-sided 4%
open2: 480 2v2 matches, one-sided 12%

## Fights shorter than a minute (sum of all rounds)
pop    under 45 s 0%  under 60 s 16%  under 30 s 0.0%   middle 82 s
quick  under 45 s 0%  under 60 s 14%  under 30 s 0.0%   middle 85 s
open   under 45 s 0%  under 60 s 21%  under 30 s 0.0%   middle 76 s

# All 1,140 sets
skills: Skystep 58  GustPalm 55  Undertow 54  TideWhip 54  Slipstream 53  CinderKick 53  Crescent 52  CometDrive 52  Downburst 51  Pillar 51  FaultLine 50  EmberRush 50  Geyser 50  Quake 50  StoneShot 49  Bulwark 49  FlareBurst 49  TideShell 47  Backdraft 45  Deflect 43
skills used a minute 12.7, time with a skill ready but no energy 0.0%, round 31 s, timeouts 0.0%
strongest sets: CinderKick+GustPalm+Skystep 68  CinderKick+Slipstream+Skystep 68  TideWhip+FaultLine+GustPalm 68  CinderKick+TideWhip+GustPalm 67  TideWhip+Slipstream+GustPalm 65  TideWhip+GustPalm+Skystep 64  TideWhip+StoneShot+Crescent 64  CinderKick+Skystep+Crescent 64  CinderKick+GustPalm+Crescent 64  Pillar+GustPalm+Skystep 62   (each about ±7; best 60 average 57)
weakest 60 on average 19
best 60 against each other: CinderKick+GustPalm+Crescent 62  CinderKick+GustPalm+Skystep 60  CinderKick+TideWhip+GustPalm 59  Pillar+GustPalm+Skystep 58  CinderKick+CometDrive+Skystep 58  GustPalm+Skystep+Crescent 58  ... worst 30

# Combo search (helpers 1 = two attackers)
helpers 0  goal time   escape false  locked 8.4 s  damage 51  (860 tried)  Downburst+CinderKick+FlareBurst/Abyss/Fire | Deflect+FaultLine+Skystep/Levi
helpers 0  goal time   escape true   locked 8.0 s  damage 48  (860 tried)  Deflect+FaultLine+GustPalm/Mountainfall/Air | Backdraft+Bulwark+Pillar/Fire
helpers 0  goal damage escape false  locked 5.7 s  damage 60  (860 tried)  Quake+Geyser+Pillar/Upheaval/Water | StoneShot+Slipstream+Deflect/Leviathan
helpers 0  goal damage escape true   locked 6.6 s  damage 65  (860 tried)  Bulwark+FaultLine+CometDrive/Leviathan/Earth | Skystep+Crescent+CinderKick/
helpers 0  goal time   escape false  locked 9.3 s  damage 55  (860 tried)  CometDrive+Bulwark+EmberRush/Inferno/Fire | FaultLine+CinderKick+GustPalm/U
helpers 0  goal time   escape true   locked 7.1 s  damage 60  (860 tried)  Bulwark+Downburst+TideShell/Sunfall/Earth | Deflect+Pillar+CometDrive/Skybr
helpers 0  goal damage escape false  locked 6.4 s  damage 60  (860 tried)  Pillar+Downburst+Crescent/Leviathan/Earth | Slipstream+Geyser+Skystep/Sunfa
helpers 0  goal damage escape true   locked 6.2 s  damage 65  (860 tried)  CinderKick+CometDrive+Skystep/Leviathan/Fire | StoneShot+Quake+Crescent/Gre
helpers 1  goal time   escape false  locked 10.9 s  damage 55  (860 tried)  CinderKick+FaultLine+Slipstream/Skybreaker/Fire | TideShell+Quake+Pillar/S
helpers 1  goal time   escape true   locked 8.7 s  damage 40  (860 tried)  Slipstream+Deflect+Skystep/StormEye/Air | TideWhip+StoneShot+Bulwark/Firebi
helpers 1  goal damage escape false  locked 5.8 s  damage 60  (860 tried)  Backdraft+CometDrive+TideShell/GreatWave/Fire | EmberRush+Downburst+Geyser/
helpers 1  goal damage escape true   locked 7.6 s  damage 60  (860 tried)  Deflect+Bulwark+CinderKick/Mountainfall/Earth | Geyser+Skystep+FaultLine/St
helpers 1  goal time   escape false  locked 10.1 s  damage 47  (860 tried)  TideWhip+StoneShot+Pillar/Tempest/Earth | CometDrive+Backdraft+TideShell/M
helpers 1  goal time   escape true   locked 9.4 s  damage 56  (860 tried)  FaultLine+Crescent+Downburst/Mountainfall/Air | Skystep+Deflect+Bulwark/Fir
helpers 1  goal damage escape false  locked 6.3 s  damage 60  (860 tried)  Bulwark+Downburst+Skystep/Skybreaker/Air | FlareBurst+FaultLine+EmberRush/F
helpers 1  goal damage escape true   locked 6.9 s  damage 65  (860 tried)  Undertow+GustPalm+Pillar/Skybreaker/Water | StoneShot+Quake+Geyser/GreatWav

# Guardian Fights

first plan: chance to win for 1, 2, 3, 4 players
 30% of attacks threaten everyone
   Challenger try  1:  beginners 0/0/1/0        average 6/2/19/20      good 40/25/70/78
   Challenger try  5:  beginners 27/14/54/61    average 73/64/93/97    good 96/95/100/100
   Champion   try  5:  beginners 9/3/24/26      average 51/34/81/86    good 88/83/98/100
   Legend     try  5:  beginners 0/0/0/0        average 4/0/0/0        good 27/2/10/10
   Legend     try 15:  beginners 4/0/0/0        average 33/4/11/12     good 77/32/60/75
 50% of attacks threaten everyone
   Challenger try  1:  beginners 1/0/0/0        average 7/0/2/1        good 39/10/34/37
   Challenger try  5:  beginners 29/5/22/19     average 73/42/76/83    good 95/89/98/100
   Champion   try  5:  beginners 12/0/4/2       average 51/16/49/52    good 89/70/92/96
   Legend     try  5:  beginners 0/0/0/0        average 5/0/0/0        good 27/0/2/1
   Legend     try 15:  beginners 5/0/0/0        average 33/2/3/4       good 78/20/40/50
 60% of attacks threaten everyone
   Challenger try  1:  beginners 0/0/0/0        average 8/0/0/0        good 36/5/17/18
   Challenger try  5:  beginners 24/3/9/5       average 71/31/66/66    good 94/82/97/99
   Champion   try  5:  beginners 8/0/1/0        average 47/10/29/29    good 88/57/84/90
   Legend     try  5:  beginners 0/0/0/0        average 3/0/0/0        good 28/0/1/0
   Legend     try 15:  beginners 4/0/0/0        average 32/1/1/1       good 78/14/27/30

new numbers: chance to win for 1, 2, 3, 4 players
 30% of attacks threaten everyone
   Challenger try  1:  beginners 0/4/10/16      average 6/34/55/73     good 40/81/92/98
   Challenger try  5:  beginners 27/66/85/94    average 73/97/99/100   good 96/100/100/100
   Champion   try  5:  beginners 9/37/58/74     average 51/84/96/99    good 88/99/100/100
   Legend     try  5:  beginners 0/2/3/3        average 4/14/30/39     good 27/49/74/83
   Legend     try 15:  beginners 4/15/32/36     average 33/56/76/91    good 77/91/96/99
 50% of attacks threaten everyone
   Challenger try  1:  beginners 1/2/1/1        average 7/17/22/33     good 39/62/70/85
   Challenger try  5:  beginners 29/46/54/73    average 73/90/94/99    good 95/99/100/100
   Champion   try  5:  beginners 12/19/26/35    average 51/69/82/92    good 89/97/99/100
   Legend     try  5:  beginners 0/0/0/0        average 5/8/11/9       good 27/39/51/63
   Legend     try 15:  beginners 5/8/13/11      average 33/46/57/67    good 78/85/93/97
 60% of attacks threaten everyone
   Challenger try  1:  beginners 0/0/0/0        average 8/10/8/12      good 36/50/53/70
   Challenger try  5:  beginners 24/31/39/50    average 71/83/89/97    good 94/98/99/100
   Champion   try  5:  beginners 8/12/11/16     average 47/60/66/79    good 88/94/97/100
   Legend     try  5:  beginners 0/0/0/0        average 3/4/4/3        good 28/29/38/43
   Legend     try 15:  beginners 4/5/7/4        average 32/36/45/48    good 78/80/89/95

# Currency and progress
## Essence an hour by activity (average player, level 4)
Duel, half won: 2.7 min a match, 2671
Duel, losing on purpose: 2.0 min, 1200
Versus PC at own level: 2.4 min, 1767;  losing on purpose 823
team2: 2.9 min, 2474
team3: 3.1 min, 2335
Brawl: 1814, 41% of rounds hit the limit
Guardian repeat clears: 1263;  a failed attempt: 0
Duel, half won, VIP + friend + Double Essence: 7052
Two friends trading wins, as fast as possible: 1.5 min a battle, 4909 each an hour, at most 600 a day with the 5-battle limit
Two friends trading wins, stretched to one minute: 1.7 min a battle, 4154 each an hour, at most 600 a day with the 5-battle limit

## Hours until every skill, ultimate, element and set is owned
story first          30 min/day: all owned at 16 / 18 / 21 h (fast/middle/slow) = 37 days | 2nd element 2.4 h, 2nd set 2.4 h, 4th element 8.8 h | story done 9.4 h | longest wait with nothing new 2.0 h, starting at 4 h
     Essence from: matches 45%, story 35%, daily quests 18%, Guardian first clears 2%, group 0%; 49201 each, 2661 an hour
story first          90 min/day: all owned at 18 / 20 / 23 h (fast/middle/slow) = 13 days | 2nd element 2.4 h, 2nd set 2.4 h, 4th element 8.7 h | story done 9.4 h | longest wait with nothing new 2.2 h, starting at 9 h
     Essence from: matches 53%, story 35%, daily quests 9%, Guardian first clears 2%, group 0%; 49194 each, 2438 an hour
a bit of everything  30 min/day: all owned at 15 / 18 / 21 h (fast/middle/slow) = 36 days | 2nd element 2.9 h, 2nd set 2.9 h, 4th element 10.0 h | story done 10.7 h | longest wait with nothing new 2.0 h, starting at 2 h
     Essence from: matches 35%, story 35%, daily quests 18%, Guardian first clears 11%, group 0%; 49333 each, 2739 an hour
a bit of everything  90 min/day: all owned at 16 / 19 / 23 h (fast/middle/slow) = 13 days | 2nd element 2.9 h, 2nd set 2.9 h, 4th element 9.9 h | story done 10.6 h | longest wait with nothing new 2.2 h, starting at 8 h
     Essence from: matches 40%, story 35%, Guardian first clears 14%, daily quests 11%, group 0%; 49336 each, 2540 an hour
battles only         30 min/day: all owned at 31 / 32 / 33 h (fast/middle/slow) = 65 days | 2nd element 2.9 h, 2nd set 1.8 h, 4th element 9.5 h | story done never | longest wait with nothing new 3.6 h, starting at 6 h
     Essence from: matches 76%, daily quests 23%, group 0%; 91185 each, 2812 an hour
battles only         90 min/day: all owned at 37 / 38 / 39 h (fast/middle/slow) = 25 days | 2nd element 3.5 h, 2nd set 2.1 h, 4th element 11.2 h | story done never | longest wait with nothing new 4.2 h, starting at 7 h
     Essence from: matches 89%, daily quests 10%, group 0%; 91166 each, 2408 an hour
Guardian hunter      30 min/day: all owned at 17 / 25 / 35 h (fast/middle/slow) = 51 days | 2nd element 3.6 h, 2nd set 3.6 h, 4th element 16.8 h | story done 17.9 h | longest wait with nothing new 4.3 h, starting at 19 h
     Essence from: story 34%, Guardian first clears 30%, daily quests 18%, matches 17%, Guardian repeats 0%, group 0%; 49753 each, 1917 an hour
Guardian hunter      90 min/day: all owned at 19 / 29 / 41 h (fast/middle/slow) = 19 days | 2nd element 3.7 h, 2nd set 3.7 h, 4th element 16.7 h | story done 17.7 h | longest wait with nothing new 4.9 h, starting at 20 h
     Essence from: story 34%, Guardian first clears 31%, matches 20%, daily quests 13%, Guardian repeats 0%, group 0%; 49727 each, 1671 an hour

## Daily quests finished on the day they were given
KOs in Brawl           newcomer  37%  regular  33%  veteran   -
combo hits             newcomer  67%  regular  70%  veteran  95%
defensive stops        newcomer  40%  regular  36%  veteran  61%
guardian               newcomer  51%  regular  53%  veteran  14%
land element skills    newcomer  59%  regular  42%  veteran  69%
land ultimates         newcomer  67%  regular  55%  veteran  92%
new mode               newcomer  61%  regular  68%  veteran  98%
perfect guards         newcomer  57%  regular  48%  veteran  88%
play matches           newcomer  55%  regular  50%  veteran  95%
reactions              newcomer  67%  regular  62%  veteran  97%
story chapter          newcomer  97%  regular  96%  veteran   -
win matches            newcomer  58%  regular  39%  veteran  65%
win with both sets     newcomer  63%  regular  52%  veteran  88%

## Matches needed to finish a skill quest: middle player / unlucky one in ten (newcomer level 2, regular 4, veteran 6)
land element skills    1 / 2   3 / 4   5 / 6
reactions              1 / 2   2 / 3   3 / 4
combo hits             1 / 2   1 / 2   2 / 4
land ultimates         1 / 2   2 / 4   4 / 6
perfect guards         2 / 3   4 / 6   4 / 6
defensive stops        3 / 9   5 / 11   9 / 19
KOs in one Brawl round   93% reach 3   93% reach 5   65% reach 8
Brawl pay by level: 1: 193  2: 224  3: 232  4: 257  5: 242  6: 246  7: 257  8: 268

# Battles only, winning 46%, then 21%
battles only         30 min/day: all owned at 32 / 33 / 35 h (fast/middle/slow) = 67 days | 2nd element 3.1 h, 2nd set 1.8 h, 4th element 9.8 h | story done never | longest wait with nothing new 3.7 h, starting at 6 h
battles only         90 min/day: all owned at 38 / 39 / 40 h (fast/middle/slow) = 26 days | 2nd element 3.7 h, 2nd set 2.2 h, 4th element 12.0 h | story done never | longest wait with nothing new 4.3 h, starting at 8 h
battles only         30 min/day: all owned at 40 / 41 / 43 h (fast/middle/slow) = 83 days | 2nd element 3.7 h, 2nd set 2.2 h, 4th element 12.4 h | story done never | longest wait with nothing new 4.6 h, starting at 8 h
battles only         90 min/day: all owned at 47 / 48 / 50 h (fast/middle/slow) = 32 days | 2nd element 4.5 h, 2nd set 2.7 h, 4th element 14.1 h | story done never | longest wait with nothing new 5.4 h, starting at 9 h
```
