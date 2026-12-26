--!strict
-- Every Guardian's health, per level, against 1, 2, 3 and 4 players. Chosen with bot parties: see
-- tests/guardians/tune.py for the clear rates they aim at. Owner: Guardian Fights (stream 10).
return {
	EmberFox = { Challenger = { 940, 1160, 1760, 2170 }, Champion = { 900, 1110, 1740, 1980 }, Legend = { 800, 940, 1290, 1520 } },
	FrostStag = { Challenger = { 910, 1180, 1870, 2330 }, Champion = { 1010, 1250, 1840, 2540 }, Legend = { 880, 890, 1230, 1480 } },
	SandWyrm = { Challenger = { 940, 1360, 2000, 2370 }, Champion = { 1200, 1770, 2650, 3310 }, Legend = { 990, 1370, 1830, 2270 } },
	ThunderRoc = { Challenger = { 750, 890, 1580, 1800 }, Champion = { 660, 810, 1500, 1920 }, Legend = { 590, 720, 1070, 1360 } },
} :: { [string]: { [string]: { number } } }
