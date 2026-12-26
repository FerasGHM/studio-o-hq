--!strict
-- Every number the simulation can change without touching the logic.
-- Fight rules come from plan/fight.md, prices and payouts from plan/progression.md.
local C = {}

C.fight = {
	ENERGY_REGEN = 6,
	PERFECT_STAGGER = 0.5,
	COMBO_DAMAGE_CAP = 60, -- half of a full health bar
	REPEAT_STUN = 0.5, -- a skill landing twice in one combo
	FALL_FASTER = 0.4, -- extra gravity per second spent airborne in a combo (assumed: the plan gives no number)
	ULT_SAFE = 5,
	MISS_RECOVERY = 0.3,
	LOW_HP = 0.35, LOW_HP_ULT = 1.3,
	SHARED_COMBO = true, -- false = the current game code: a second attacker resets every combo limit
	BRAWL_ESCAPE_REFUND = true,
	ENERGY_FREE = false, -- true removes energy as a limit, to see what it does
	MATCH_ULT_CARRIES = false, -- the plan does not say; the meter starts empty each round
}
C.moves = {} :: { [string]: { [string]: any } } -- overrides by move id, e.g. EmberRush = { startup = 0.35 }

C.match = {
	ROUND = 99, TEAM_ROUND = 120, BRAWL = 480, WINS = 2,
	BETWEEN_ROUNDS = 6, INTRO = 13, OUTRO = 10, -- intro = 10 s versus screen + 3 s countdown; the other two are assumed
	QUEUE = 15, LOBBY = 30, -- waiting and menus between matches (assumed)
}

C.pay = {
	loss = 80, win = 160, pcSame = 0.6, pcEasy = 0.2,
	brawlMinute = 20, brawlKo = 20, brawlMax = 240,
	dailyQuest = 150, dailyQuests = 3,
	story = { prologue = 150, chapter = 300, boss = 600, guardian = 1500, finale = 2000 },
	guardianFirst = { 1000, 1500, 2500 }, guardianRepeat = 120,
}
C.price = {
	thirdBasicFirst = 150, secondUltFirst = 400, thirdBasicLater = 1000, basicUltLater = 2500,
	advanced = { 1500, 2000, 2500, 3000, 3500, 4000 }, -- by how many are already owned; the last repeats
	secondSet = 5000, elements = { 3000, 10000, 20000 }, guardianUlt = 6000,
}
C.gates = { temple2 = 15, temple3 = 30, element3 = 15, element4 = 30 }
C.group = 500 -- one-off for joining the Roblox group
return C
