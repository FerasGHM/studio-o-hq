--!strict
-- Every Guardian's health, per level, against 1, 2, 3 and 4 players. Chosen with bot parties: see
-- tests/guardians/tune.py for the clear rates they aim at. Owner: Guardian Fights (stream 10).
return {
	EmberFox = { Challenger = { 950, 1120, 1670, 2090 }, Champion = { 880, 1080, 1720, 1950 }, Legend = { 820, 920, 1230, 1400 } },
	FrostStag = { Challenger = { 870, 1110, 1720, 2210 }, Champion = { 950, 1140, 1850, 2400 }, Legend = { 840, 850, 1180, 1420 } },
	SandWyrm = { Challenger = { 920, 1360, 1960, 2270 }, Champion = { 1110, 1650, 2520, 3090 }, Legend = { 1000, 1230, 1810, 2150 } },
	ThunderRoc = { Challenger = { 740, 920, 1330, 1620 }, Champion = { 620, 730, 1420, 1770 }, Legend = { 520, 560, 940, 1230 } },
} :: { [string]: { [string]: { number } } }
