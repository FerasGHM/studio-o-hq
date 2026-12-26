--!strict
-- Every Guardian's health, per level, against 1, 2, 3 and 4 players. Chosen with bot parties: see
-- tests/guardians/tune.py for the clear rates they aim at. Owner: Guardian Fights (stream 10).
return {
	EmberFox = { Challenger = { 960, 1200, 1790, 2360 }, Champion = { 920, 1170, 1820, 2090 }, Legend = { 840, 960, 1290, 1490 } },
	FrostStag = { Challenger = { 900, 1260, 1920, 2600 }, Champion = { 1060, 1260, 2120, 2650 }, Legend = { 940, 970, 1280, 1600 } },
	SandWyrm = { Challenger = { 970, 1430, 2120, 2700 }, Champion = { 1190, 1770, 2800, 3570 }, Legend = { 1120, 1500, 2040, 2500 } },
	ThunderRoc = { Challenger = { 720, 1000, 1620, 1920 }, Champion = { 650, 890, 1660, 2090 }, Legend = { 580, 620, 1050, 1460 } },
} :: { [string]: { [string]: { number } } }
