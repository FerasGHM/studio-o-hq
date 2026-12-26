--!strict
-- The Thunder Roc: stays in the air. Its lightning marks the ground a second early, and struck ground stays charged.
-- It can be hit when it has dived, or by a player who is up in the air next to it. Source: plan/modes.md.
-- Owner: Guardian Fights (stream 10).
local UP = 20 -- strikes reach 8 studs up or down and area skills 14, so a jump or a launch is needed
local CHARGED = { time = 8, dps = 6 }

local bolt = { id = "Lightning", hit = { kind = "circle", range = 0, radius = 6.5 }, aim = "target", follow = 0.6, y = UP, openY = UP, delay = 1, count = 3, gap = 0.7, opening = 0, damage = 16, leave = CHARGED }
local dive = { id = "Dive", hit = { kind = "lane", range = 64, width = 5 }, travel = "lane", y = UP, delay = 1.05, active = 0.55, opening = 4.6, damage = 22, knock = { push = 40, down = true } }
local talon = { id = "TalonDrop", hit = { kind = "circle", range = 0, radius = 9 }, aim = "target", follow = 0.5, travel = "mark", y = UP, delay = 1.1, opening = 3.8, damage = 20 }
local gust = { id = "WingGust", hit = { kind = "cone", range = 46, angle = 32 }, y = UP, openY = UP, delay = 0.95, opening = 0, damage = 10, knock = { push = 75, lift = 24 } }
local storm = { id = "StormFront", hit = { kind = "circle", range = 0, radius = 7 }, aim = "random", marks = 6, y = UP, openY = UP, delay = 1.1, count = 2, gap = 0.8, opening = 0, damage = 16, leave = { time = 5, dps = 6 } }
local clap = { id = "ThunderRing", hit = { kind = "ring", range = 52, width = 2.5 }, y = 0, delay = 1.1, active = 1.3, jump = true, guard = "no", everyone = true, opening = 3.4, damage = 18 }
local eye = { id = "EyeOfTheStorm", hit = { kind = "all", range = 90 }, y = UP, delay = 2.6, guard = "no", everyone = true, opening = 4.4, damage = 24, aim = function(b: any): { any }
	-- One calm circle, never far from the middle.
	local a, r = b.rng() * math.pi * 2, 10 + b.rng() * 14
	return { { x = 0, z = 0, shape = { kind = "all", range = 90, safe = { { x = math.cos(a) * r, z = math.sin(a) * r, radius = 11 } } } } }
end }
local function with(a: any, more: any): any
	local out = table.clone(a)
	for k, v in more do out[k] = v end
	return out
end

local sweep = { id = "WingSweep", hit = { kind = "sweep", range = 54, width = 2.4, turn = 360 }, y = 0, delay = 1.3, active = 2, jump = true, guard = "no", everyone = true, opening = 3, damage = 18 }
local part = { id = "ForkedBolt", hit = { kind = "circle", range = 0, radius = 13 }, aim = "pair", y = UP, openY = UP, delay = 2, guard = "no", opening = 0, damage = 20 }
local hunt = with(dive, { id = "DiveTheFar", aim = "far", delay = 1.2 })

return {
	id = "ThunderRoc", name = "Thunder Roc", element = "Air", size = 5, walk = 12, near = 14, reach = 50, 
	health = { Challenger = { 740, 920, 1330, 1620 }, Champion = { 620, 730, 1420, 1770 }, Legend = { 520, 560, 940, 1230 } },
	-- A bare mountain top with a few patches of grass and one rain pool.
	ground = function(x: number, z: number): string
		if (x - 21) ^ 2 + (z - 10) ^ 2 < 5 then return "Pool" end
		return if (x - 10) ^ 2 + (z - 12) ^ 2 < 12 or (x - 18) ^ 2 + (z - 22) ^ 2 < 10 then "Grass" else "Stone"
	end,
	phases = {
		{ untilHealth = 0.66, hint = "guardians.ThunderRoc1", y = UP, attacks = { bolt, dive, gust, talon }, champion = { with(bolt, { id = "ChainLightning", count = 5, gap = 0.5, delay = 0.9 }) }, group = { part, hunt } },
		{ untilHealth = 0.33, hint = "guardians.ThunderRoc2", y = UP, attacks = { storm, with(dive, { count = 2 }), bolt, clap }, champion = { with(talon, { id = "TwinTalons", count = 2, delay = 0.95 }) }, group = { hunt, sweep } },
		{ untilHealth = 0, hint = "guardians.ThunderRoc3", y = UP, rest = 0.6, attacks = { eye, bolt, with(dive, { count = 3, delay = 0.95 }), storm, talon, clap }, champion = { with(gust, { id = "Downburst", hit = { kind = "circle", range = 0, radius = 18 } }) }, group = { part, sweep } },
	},
}
