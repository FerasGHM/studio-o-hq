--!strict
-- Every Guardian's health, per level, against 1, 2, 3 and 4 players. Chosen with bot parties: see
-- tests/guardians/tune.py for the clear rates they aim at. Owner: Guardian Fights (stream 10).
return {
	EmberFox = { Challenger = { 970, 1150, 1670, 2130 }, Champion = { 850, 1150, 1670, 2040 }, Legend = { 770, 940, 1250, 1390 } },
	FrostStag = { Challenger = { 960, 1110, 1760, 2300 }, Champion = { 1050, 1250, 1850, 2410 }, Legend = { 920, 970, 1190, 1430 } },
	SandWyrm = { Challenger = { 1060, 1360, 2010, 2390 }, Champion = { 1190, 1710, 2490, 3160 }, Legend = { 970, 1450, 1710, 2280 } },
	ThunderRoc = { Challenger = { 700, 990, 1490, 1700 }, Champion = { 640, 790, 1520, 1850 }, Legend = { 600, 620, 990, 1210 } },
} :: { [string]: { [string]: { number } } }
