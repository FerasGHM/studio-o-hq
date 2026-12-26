--!strict
-- Skyhaven's two fights: The Rooftops and Eye Wall.
local Parts = require("./AirParts")
local Y, BOTTOM = 40, 18
local WREN = "story.mentor.Air"

---------------------------------------------------------------- 2 The Rooftops
-- Three roofs, each narrow in its own way: a long one, two with a gap between them, a cross.
local function at(x: number, z: number, y: number?): any return { x = x, y = y or Y, z = z } end
local LONG, PAIR, CROSS = 0, -82, -172 -- where along z each one lies
local solids: { any } = {
	{ x = 0, y = Y, z = LONG, w = 18, d = 76, h = 5, look = "roof" },
	{ x = 0, y = Y, z = -46, w = 7, d = 18, h = 1, look = "wood" }, -- a plank bridge
	{ x = -13, y = Y, z = PAIR, w = 18, d = 56, h = 5, look = "tile" }, { x = 13, y = Y, z = PAIR, w = 18, d = 56, h = 5, look = "tile" }, { x = 0, y = Y, z = -58, w = 14, d = 8, h = 3, look = "wood" },
	{ x = 0, y = Y, z = -84, w = 13, d = 7, h = 1, look = "wood" }, { x = 0, y = Y, z = -106, w = 14, d = 8, h = 3, look = "wood" },
	{ x = 0, y = Y, z = -118, w = 7, d = 18, h = 1, look = "wood" }, { x = 0, y = Y, z = -133, w = 9, d = 12, h = 3, look = "marble" },
	{ x = 0, y = Y, z = CROSS, w = 16, d = 66, h = 5, look = "roof" }, { x = 0, y = Y, z = CROSS, w = 66, d = 16, h = 5, look = "roof" }, { x = 0, y = Y, z = CROSS, w = 30, d = 30, h = 5, turn = 45, look = "marble" },
}
-- For the test player: from one of the two roofs to the other by the nearest plank.
local function cross(stage: any, me: any): any
	local foe, d0 = nil, math.huge
	for _, e in stage.foes do
		local d = (e.f.x - me.x) ^ 2 + (e.f.z - me.z) ^ 2
		if e.f.state ~= "dead" and d < d0 then foe, d0 = e.f, d end
	end
	if not foe or foe.x * me.x > 0 and math.abs(me.x) > 5 then return nil end
	local best = -58
	for _, z in { -84, -106 } do if math.abs(me.z - z) < math.abs(me.z - best) then best = z end end
	if math.abs(me.z - best) > 2.5 then return { x = if me.x > 0 then 9 else -9, z = best, act = "stand" } end
	return { x = if foe.x > 0 then 9 else -9, z = best, act = "stand" }
end
local function arms(stage: any, me: any): any
	local foe, d0 = nil, math.huge
	for _, e in stage.foes do
		local d = (e.f.x - me.x) ^ 2 + (e.f.z - me.z) ^ 2
		if e.f.state ~= "dead" and d < d0 then foe, d0 = e.f, d end
	end
	local mz = me.z - CROSS
	if not foe or math.abs(me.x) < 9 and math.abs(mz) < 9 then return nil end
	-- On an arm: back to the middle, unless the enemy is on the same one.
	if math.abs(me.x) > 8 and math.abs(foe.z - CROSS) < 8 and foe.x * me.x > 0 or math.abs(mz) > 8 and math.abs(foe.x) < 8 and (foe.z - CROSS) * mz > 0 then return nil end
	return { x = 0, z = CROSS, act = "stand" }
end
local rooftops = {
	id = "Air2", temple = "Air", index = 2, kind = "fight", name = "story.Air2.name", map = "Air/Rooftops", sky = "evening", bottom = BOTTOM, solids = solids,
	start = { at(0, 30), at(4, 30) }, goal = {}, lines = {}, reward = { essence = 300, items = {} },
	steps = {
		{ objective = "story.Air2.1", each = Parts.within(at(0, LONG), 18, 76), say = { "story.Air2.a", "story.Air2.b" }, hint = "story.Air2.hint", waves = {
			{ { kind = "Brawler", count = 2, at = { at(-3, -8), at(3, -14) } } },
			{ { kind = "Brawler", count = 2, at = { at(0, -10), at(0, -20) } }, { kind = "Dancer", at = { at(0, -30) } } },
			{ { kind = "Warden", count = 2, at = { at(-4, -16), at(4, -16) } }, { kind = "Brawler", at = { at(0, -28) } } },
			{ { kind = "Dancer", count = 2, at = { at(-3, -12), at(3, -24) } }, { kind = "Thrower", at = { at(0, -33) } } },
		} },
		{ objective = "story.Air2.2", route = { at(0, 0), at(0, -34), at(0, -58) }, reach = { x = 0, y = Y, z = -58, r = 6 }, spots = { { x = 0, y = Y, z = -30, r = 8 }, { x = 0, y = Y, z = -58, r = 6 } } },
		{ objective = "story.Air2.3", each = Parts.within(at(0, PAIR), 44, 56), say = { "story.Air2.c" }, checkpoint = true, at = { at(-12, -62), at(12, -62) }, hint = "story.Air2.hint", solve = cross, waves = {
			{ { kind = "Thrower", count = 2, at = { at(-13, -104), at(13, -104) } }, { kind = "Brawler", count = 1, at = { at(13, -90) } } },
			{ { kind = "Dancer", count = 2, at = { at(-13, -100), at(13, -100) } }, { kind = "Thrower", at = { at(13, -78) } } },
			{ { kind = "Hawk", count = 2, at = { at(-13, -90), at(13, -90) } }, { kind = "Warden", at = { at(-13, -100) } } },
		} },
		{ objective = "story.Air2.2", route = { at(0, -58), at(9, -60), at(11, -100), at(0, -106), at(0, -122), at(0, -133), at(0, -146) }, reach = { x = 0, y = Y, z = -146, r = 6 }, spots = { { x = 0, y = Y, z = -106, r = 6 }, { x = 0, y = Y, z = -146, r = 6 } } },
		{ objective = "story.Air2.4", each = Parts.within(at(0, CROSS), 66, 66), say = { { who = WREN, key = "story.Air2.d" } }, checkpoint = true, at = { at(0, -146), at(4, -146) }, hint = "story.Air2.hint2", solve = arms, waves = {
			{ { kind = "WindDancer", count = 2, at = { at(-26, CROSS), at(26, CROSS) } } },
			{ { kind = "Thrower", count = 2, at = { at(-28, CROSS), at(28, CROSS) } }, { kind = "Brawler", count = 2, at = { at(0, CROSS - 26), at(0, CROSS - 18) } } },
			{ { kind = "WindDancer", count = 2, at = { at(-26, CROSS), at(0, CROSS - 26) } }, { kind = "Hawk", at = { at(26, CROSS) } } },
		}, after = { "story.Air2.e" } },
	},
}

---------------------------------------------------------------- 5 Eye Wall
-- The ring of cloud around the Storm Eye. The wind turns every 12 seconds and pushes everyone; shots
-- bend with it. Each wave has more wind and other Hushed.
local RIM = { { x = -40, z = -34 }, { x = 40, z = -34 }, { x = 0, z = -46 }, { x = -44, z = 10 }, { x = 44, z = 10 } }
local SIDES = { 90, 210, 330, 45, 180, 300 }
local START = { { x = 0, z = 24 }, { x = 6, z = 24 } }
local eyeWall = {
	id = "Air5", temple = "Air", index = 5, kind = "fight", name = "story.Air5.name", map = "Air/EyeWall", sky = "storm", ground = function(x: number, z: number): string
		local d = math.sqrt((x - 15.5) ^ 2 + (z - 15.5) ^ 2)
		return if d > 12 or d < 4 or (d > 7.5 and d < 8.5) then "Stone" else "Grass"
	end,
	start = START, goal = {}, lines = {}, reward = { essence = 300, items = {} },
	steps = {
		{ objective = "story.Air5.1", say = { "story.Air5.a", { who = WREN, key = "story.Air5.b" } }, at = START, spawns = RIM, wind = Parts.turning(5, 12, SIDES), bend = 0.7, hint = "story.Air5.hint", waves = {
			{ { kind = "Thrower", count = 1 }, { kind = "Brawler", count = 2 } },
			{ { kind = "Thrower", count = 1 }, { kind = "Dancer", count = 1 }, { kind = "Brawler", count = 1 } },
		} },
		{ objective = "story.Air5.2", say = { "story.Air5.c" }, checkpoint = true, at = START, spawns = RIM, wind = Parts.turning(6.5, 12, SIDES), bend = 0.9, hint = "story.Air5.hint", waves = {
			{ { kind = "Hawk", count = 2 }, { kind = "Brawler", count = 1 } },
			{ { kind = "Warden", count = 1 }, { kind = "Thrower", count = 1 }, { kind = "Brawler", count = 1 } },
		} },
		{ objective = "story.Air5.3", say = { { who = WREN, key = "story.Air5.d" } }, checkpoint = true, at = START, spawns = RIM, wind = Parts.turning(8, 12, SIDES), bend = 1.1, hint = "story.Air5.hint2", waves = {
			{ { kind = "WindDancer", count = 2, hp = 42 } },
			{ { kind = "Dancer", count = 1 }, { kind = "Hawk", count = 1 }, { kind = "Thrower", count = 1 } },
		}, after = { "story.Air5.e" } },
	},
}
return { rooftops = Parts.settle(rooftops), eyeWall = Parts.settle(eyeWall) }
