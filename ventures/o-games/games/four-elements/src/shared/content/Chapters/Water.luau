--!strict
-- The nine chapters of the Water temple, in order. Owner: that temple's agent (stream 9). Source: plan/story.md.
-- Places made of many solids are in WaterParts.luau, the three bosses in WaterBosses.luau.
local Stage = require("../../story/Stage")
local Skills = require("../Skills")
local Parts = require("./WaterParts")

local function set(e: string, a: number, b: number, ult: number): any
	local list = Skills.of("skill", e, "basic")
	return { skills = { list[a], list[b] }, ult = Skills.of("ult", e, "basic")[ult], lead = e, name = "" }
end
local START = { { x = 0, z = 20 }, { x = 6, z = 20 } }

---------------------------------------------------------------- 1 Low Tide
-- Wet ground wherever the sea is deep enough to slow: that is where eels can come up.
local function shore(stage: any, dt: number)
	if not Parts.tick(stage, dt, 1) then return end
	Parts.cells(stage, function(c, x, z)
		c.wet = if (stage.course:floor(x, z, stage.t, 1e3) or 0) < stage.flood - 0.5 then 1 else 0
		c.mud = 0
	end)
end
local SEA = { { x = -40, z = -20 }, { x = 40, z = -20 }, { x = 0, z = -44 }, { x = -38, z = 22 }, { x = 38, z = 22 } }

---------------------------------------------------------------- 2 The Dry Fountain
local EAST, WEST, MIDDLE = { 18, -16, 56, 44 }, { -56, -16, -18, 44 }, { -18, -34, 18, 34 } -- the three basins: x, z to x, z
local FULL = { wheelA = EAST, wheelB = WEST, wheelC = MIDDLE }
local LIFTS = { wheelA = { "crateE1", "crateE2" }, wheelB = { "crateW1", "crateW2" }, wheelC = {} } :: { [string]: { string } }
local function fountain(stage: any)
	for id, list in LIFTS do
		for _, c in list do stage:solid(c, stage:on(id)); stage:solid(c .. "low", not stage:on(id)) end
	end
end
local function basins(stage: any, dt: number)
	fountain(stage)
	if not Parts.tick(stage, dt, 1) then return end
	Parts.soak(stage, function(x, z)
		for id, r in FULL do if stage:on(id) and Parts.within(r, x, z) then return true end end
		return false
	end)
end
local function crate(id: string, x: number, y: number, z: number): (any, any)
	return { id = id, x = x, y = y, z = z, w = 9, d = 9, h = 5, off = true, look = "wood", turn = 8 }, { id = id .. "low", x = x, y = 2.5, z = z, w = 9, d = 9, h = 2.5, look = "wood", turn = 8 }
end
local e1, e1low = crate("crateE1", 28, 5, 30)
local e2, e2low = crate("crateE2", 38, 9, 20)
local w1, w1low = crate("crateW1", -28, 5, 30)
local w2, w2low = crate("crateW2", -38, 9, 20)
local FOUNTAIN: { any } = {
	{ id = "poolE", x = 37, y = 4, z = 14, w = 38, d = 60, h = 4, water = 0.4, off = true, look = "water" },
	{ id = "poolW", x = -37, y = 4, z = 14, w = 38, d = 60, h = 4, water = 0.4, off = true, look = "water" },
	{ id = "poolM", x = 0, y = 1.4, z = 0, w = 36, d = 68, h = 1.4, water = 0.4, off = true, look = "water" },
	{ x = 0, y = 2.5, z = 0, w = 20, d = 20, look = "marble" }, { x = 0, y = 2.5, z = 0, w = 20, d = 20, turn = 45, look = "marble" },
	e1, e1low, e2, e2low, w1, w1low, w2, w2low,
	-- The east gallery, broken in two places
	{ x = 50, y = 13, z = 11, w = 12, d = 14, h = 13, look = "stone" }, { x = 50, y = 13, z = -8, w = 11, d = 10, h = 2, look = "stone" }, { x = 50, y = 13, z = -30, w = 12, d = 20, h = 13, look = "stone" },
	-- The aqueduct: up the west side, then along the north wall to the fountain's head
	{ x = -50, y = 13, z = 11, w = 12, d = 14, h = 13, look = "stone" }, { x = -50, y = 14.5, z = -6, w = 9, d = 8, h = 2, look = "stone" }, { x = -50, y = 16, z = -20, w = 9, d = 8, h = 2, crumble = 1, look = "tile" },
	{ x = -48, y = 17, z = -37, w = 13, d = 14, h = 17, look = "stone" }, { x = -31, y = 17.5, z = -44, w = 8, d = 9, h = 2, crumble = 1, look = "tile" }, { x = -20, y = 18, z = -44, w = 7, d = 9, h = 2, move = { y = 3, time = 5 }, look = "wood" },
	{ x = 0, y = 19, z = -45, w = 24, d = 14, h = 19, look = "marble" },
}

---------------------------------------------------------------- 3 The Flooding Stair
local stairs, plugs, ways = Parts.stairs()
local ICICLE: any = { untilHealth = 0, rest = 2.4, attacks = { { id = "Icicle", aim = "target", hit = { kind = "circle", range = 0, radius = 4 }, delay = 1.1, opening = 0, damage = 10, element = "Water" } } }
local RISING = { 1.1, 1.2, 1.3, 1.5 } -- how fast the water climbs in each shaft, studs a second
local function climb(k: number, more: any): any
	local w = ways[k]
	local step: any = Parts.plugStep(w)
	step.route, step.spots, step.checkpoint = w.route, w.spots, true
	step.objective = "story.Water3." .. k
	step.at = { { x = w.route[1].x, y = w.route[1].y, z = w.route[1].z } }
	step.reach = { x = 0, y = w.hall.y, z = w.hall.z, r = 14 }
	step.flood = { from = w.shaft.y - 16, rate = RISING[k], to = w.hall.y - 3, damage = 14 }
	for key, v in more do step[key] = v end
	return step
end
local function landing(k: number, waves: any, more: any): any
	local h = ways[k].hall
	local step: any = {
		objective = "story.Water3.hall", waves = waves, checkpoint = true, at = { { x = h.x, y = h.y, z = h.z + 12 }, { x = h.x + 6, y = h.y, z = h.z + 12 } },
		spawns = { { x = -16, z = h.z - 8 }, { x = 16, z = h.z - 8 }, { x = 0, z = h.z - 15 }, { x = 16, z = h.z + 8 } }, flood = { from = h.y - 4, rate = 0 },
	}
	for key, v in more do step[key] = v end
	return step
end

return {
	{
		id = "Water1", temple = "Water", index = 1, kind = "fight", name = "story.Water1.name", map = "Water/LowTide", sky = "morning", start = START, goal = {}, lines = {},
		reward = { essence = 300, items = {} }, solids = Parts.bar(),
		ground = function(x, z) return if math.max(math.abs(x - 15.5), math.abs(z - 15.5)) < 8 then "Stone" else "Sand" end,
		steps = {
			{ objective = "story.Water1.1", say = { "story.Water1.a", "story.Water1.b" }, spawns = SEA, flood = { from = 0.3, rate = 0, slow = 0.4 }, waves = {
				{ { kind = "Crab", count = 1 } }, { { kind = "Crab", count = 1 }, { kind = "Brawler", count = 2 } },
			} },
			{ objective = "story.Water1.2", say = { "story.Water1.c" }, checkpoint = true, at = START, spawns = SEA, flood = { from = 0.4, rate = 0.04, to = 2.7, slow = 0.4 }, each = shore, waves = {
				{ { kind = "Thrower", count = 2 }, { kind = "Brawler", count = 1 } }, { { kind = "Eel", count = 2 } }, { { kind = "Eel", count = 1 }, { kind = "Dancer", count = 1 }, { kind = "Crab", count = 1 } },
			}, after = { "story.Water1.d" } },
			{
				objective = "story.Water1.3", hint = "story.Water1.hint", at = { { x = 2, z = 9 }, { x = 8, z = 8 } }, spawns = { { x = 4, z = -12 } }, flood = { from = 1.6, rate = 0.022, to = 4.3, slow = 0.4 }, each = shore,
				rival = { name = "story.Water1.rival", level = 3, hp = 250, power = 0.5, look = "Hushed", phases = 2, kit = function() return { sets = { set("Water", 1, 2, 1) } } end,
					turn = function(stage, _, n) if n == 2 then stage:line("story.Water1.e") end end },
				after = { "story.Water1.f", "story.Water1.g" },
			},
		},
	},
	{
		id = "Water2", temple = "Water", index = 2, kind = "puzzle", name = "story.Water2.name", map = "Water/DryFountain", sky = "noon", start = { { x = 0, z = 44 }, { x = 6, z = 44 } }, goal = {}, lines = {},
		reward = { essence = 300, items = {} }, solids = FOUNTAIN, ground = function() return "Stone" end,
		devices = {
			{ id = "wheelA", kind = "wheel", x = 0, z = -30, opens = "poolE" },
			{ id = "wheelB", kind = "wheel", x = 51, y = 13, z = -36, opens = "poolW" },
			{ id = "wheelC", kind = "wheel", x = 0, y = 19, z = -47, opens = "poolM" },
		},
		steps = {
			{ objective = "story.Water2.1", say = { "story.Water2.a", "story.Water2.b" }, start = fountain, waves = { { { kind = "Brawler", count = 2 }, { kind = "Thrower", count = 1 } }, { { kind = "Warden", count = 1 }, { kind = "Crab", count = 1 } } } },
			{ objective = "story.Water2.2", say = { "story.Water2.c" }, all = { "wheelA" }, solve = function(stage) return Parts.next(stage, { "wheelA" }) end, each = basins, after = { "story.Water2.d" }, quiet = 2 },
			{
				objective = "story.Water2.3", hint = "story.Water2.hint1", checkpoint = true, at = { { x = 10, z = 40 }, { x = 4, z = 40 } }, all = { "wheelB" }, start = fountain, each = basins,
				route = { { x = 14, y = 0, z = 38 }, { x = 28, y = 5, z = 30 }, { x = 38, y = 9, z = 20 }, { x = 50, y = 13, z = 11 }, { x = 50, y = 13, z = -8 }, { x = 50, y = 13, z = -32 } },
				spots = { { x = 50, y = 13, z = 11 } }, stream = { of = { { kind = "Thrower" } }, alive = 1, every = 10, first = 6 }, spawns = { { x = 30, z = -30 }, { x = 8, z = 0 } },
				solve = function(stage, me) return if me.y > 11 and me.z < -21 then Parts.next(stage, { "wheelB" }) else nil end,
				after = { "story.Water2.e" }, quiet = 2,
			},
			{ objective = "story.Water2.4", checkpoint = true, at = { { x = 0, z = -30 }, { x = 6, z = -30 } }, start = fountain, each = basins, spawns = { { x = 0, z = 40 }, { x = 12, z = -20 }, { x = -12, z = -20 } }, waves = { { { kind = "Eel", count = 2 }, { kind = "Dancer", count = 1 } }, { { kind = "Eel", count = 1 }, { kind = "Brawler", count = 2 } } } },
			{
				objective = "story.Water2.5", hint = "story.Water2.hint2", checkpoint = true, at = { { x = -10, z = 40 }, { x = -4, z = 40 } }, all = { "wheelC" }, start = fountain, each = basins,
				route = { { x = -14, y = 0, z = 38 }, { x = -28, y = 5, z = 30 }, { x = -38, y = 9, z = 20 }, { x = -50, y = 13, z = 11 }, { x = -50, y = 14.5, z = -6 }, { x = -50, y = 16, z = -20 }, { x = -48, y = 17, z = -38 }, { x = -31, y = 17.5, z = -44 }, { x = -20, y = 19, z = -44 }, { x = 0, y = 19, z = -45 } },
				spots = { { x = -50, y = 13, z = 11 }, { x = -48, y = 17, z = -38 } }, stream = { of = { { kind = "Thrower" } }, alive = 1, every = 10, first = 6 }, spawns = { { x = -28, z = -30 }, { x = -12, z = 0 } },
				solve = function(stage, me) return if me.y > 17 and me.x > -13 then Parts.next(stage, { "wheelC" }) else nil end,
				after = { "story.Water2.f" },
			},
			{ objective = "story.Water2.6", checkpoint = true, at = { { x = 0, z = 14 }, { x = 6, z = 14 } }, start = fountain, each = basins, spawns = { { x = -14, z = 30 }, { x = 14, z = 30 }, { x = 0, z = -30 } }, waves = { { { kind = "Eel", count = 2 }, { kind = "Crab", count = 1 } }, { { kind = "Warden", count = 1 }, { kind = "Dancer", count = 1 }, { kind = "Eel", count = 1 } } }, after = { "story.Water2.g" } },
		},
	},
	{
		id = "Water3", temple = "Water", index = 3, kind = "run", name = "story.Water3.name", map = "Water/FloodingStair", sky = "cave", start = { { x = -17, y = 20, z = 17 }, { x = -14, y = 20, z = 17 } }, goal = {}, lines = {},
		reward = { essence = 300, items = {} }, solids = stairs, devices = plugs, bottom = 6,
		steps = {
			climb(1, { say = { "story.Water3.a", "story.Water3.b" } }),
			landing(1, { { { kind = "Brawler", count = 2 }, { kind = "Crab", count = 1 } }, { { kind = "Dancer", count = 1 }, { kind = "Thrower", count = 1 } } }, { after = { "story.Water3.c" } }),
			climb(2, { hint = "story.Water3.hint1" }),
			landing(2, { { { kind = "Warden", count = 1 }, { kind = "Thrower", count = 2 } } }, {}),
			climb(3, { hint = "story.Water3.hint2", hazards = ICICLE, say = { "story.Water3.d" } }),
			landing(3, { { { kind = "Crab", count = 2 }, { kind = "Dancer", count = 1 } } }, { hazards = ICICLE }),
			climb(4, { hint = "story.Water3.hint2", hazards = ICICLE, say = { "story.Water3.e" }, after = { "story.Water3.f" } }),
		},
	},
} :: { Stage.Chapter }
