--!strict
-- The nine chapters of the Earth temple, in order. Owner: that temple's agent (stream 9). Source: plan/story.md.
-- What they share is in EarthParts, the three bosses are in EarthBosses.
local Bosses = require("./EarthBosses")
local Parts = require("./EarthParts")

local function reward(essence: number, look: string?): any return { essence = essence, items = if look then { "look:" .. look } else {} } end
local function phase(rest: number, attacks: { any }): any return { untilHealth = 0, rest = rest, attacks = attacks } end

---------------------------------------------------------------- 1. Rockfall
local function canyon(x: number, z: number): string
	local side = math.abs(x - 15.5) + math.sin(z * 0.7) * 1.6
	if side > 12 then return "Stone" end
	if (x - 9) ^ 2 + (z - 21) ^ 2 < 9 or (x - 21) ^ 2 + (z - 10) ^ 2 < 7 then return "Grass" end
	return if side > 9.5 and (x * 3 + z) % 5 < 2 then "Stone" else "Sand"
end
local MOUTH = { { x = -14, z = -40 }, { x = 14, z = -40 }, { x = 0, z = -44 } }
local BOTH = { { x = -16, z = -42 }, { x = 16, z = -42 }, { x = -16, z = 42 }, { x = 16, z = 42 } }
local rockfall = {
	id = "Earth1", temple = "Earth", index = 1, kind = "fight", name = "story.Earth1.name", map = "Earth/Rockfall", sky = "day", ground = canyon, goal = {}, lines = {},
	start = { { x = 0, z = 34 }, { x = 6, z = 34 } }, reward = reward(300),
	steps = {
		-- One rock at a time, to learn the shadow.
		{ objective = "story.Earth1.1", say = { "story.Earth1.a", "story.Earth1.b" }, spawns = MOUTH, start = Parts.wire, hazards = phase(5, { Parts.rock() }),
			waves = { { { kind = "Brawler", count = 2 } }, { { kind = "Thrower", count = 2 }, { kind = "Brawler", count = 1 } } } },
		-- Three minutes under the cliff. The rock gets thicker; a boulder hits the Hushed as well.
		{ objective = "story.Earth1.2", say = { "story.Earth1.c", "story.Earth1.d" }, hint = "story.Earth1.hint", checkpoint = true, spawns = BOTH, start = Parts.wire, time = 180,
			stream = { of = { { kind = "Brawler" }, { kind = "Dancer" }, { kind = "Brawler" }, { kind = "Thrower" }, { kind = "Warden" } }, alive = 2, every = 8 },
			hazards = phase(2.6, {
				Parts.rock({ count = 3, gap = 0.9 }),
				Parts.rock({ id = "RockRain", aim = "random", marks = 9, follow = 0, delay = 1.4, when = function(b: any) return b.stage.since > 45 end }),
				Parts.rows(7, 0.65),
				Parts.rock({ id = "RockPair", count = 5, gap = 0.7, when = function(b: any) return b.stage.since > 100 end }),
			}) },
		{ objective = "story.Earth1.3", say = { "story.Earth1.e" }, hint = "story.Earth1.hint2", checkpoint = true, spawns = { { x = -10, z = -42 }, { x = 10, z = -42 } }, start = Parts.wire,
			hazards = phase(4.5, { Parts.rock({ count = 2, gap = 1 }) }),
			waves = { { { kind = "Sentinel", count = 1 } }, { { kind = "Sentinel", count = 1 }, { kind = "Thrower", count = 1 } } }, after = { "story.Earth1.f" } },
	},
}

---------------------------------------------------------------- 2. The Broken Bridge
-- Four rock tables in a line toward -z, 40 studs up. Three gaps, each with its own row of pillars.
local TOP = 40
local function pillars(list: { any }): { any }
	local out = {}
	for _, p in list do table.insert(out, { id = p[1], off = true, x = p[2], y = TOP, z = p[3], w = 7, d = 7, h = 30, look = "slate" }) end
	return out
end
local function plate(id: string, x: number, z: number, opens: string, mark: string): any
	return { id = id, kind = "plate", x = x, y = TOP, z = z, radius = 2.6, by = "stand", time = 1e5, opens = opens, mark = mark }
end
local bridgeSolids: { any } = {
	{ x = 0, y = TOP, z = 126, w = 48, d = 44, h = 30, look = "rock" }, { x = 0, y = TOP, z = 41, w = 48, d = 40, h = 30, look = "rock" },
	{ x = 0, y = TOP, z = -57, w = 48, d = 40, h = 30, look = "rock" }, { x = 0, y = TOP, z = -120, w = 36, d = 28, h = 30, look = "rock" }, { x = 0, y = TOP, z = -193, w = 48, d = 36, h = 30, look = "rock" },
}
-- Low walls along the sides, so the only way off is forward.
for _, s in { { 126, 44, 24 }, { 41, 40, 24 }, { -57, 40, 24 }, { -120, 28, 18 }, { -193, 36, 24 } } do
	for _, side in { -1, 1 } do table.insert(bridgeSolids, { x = side * (s[3] - 1), y = TOP + 3, z = s[1], w = 2, d = s[2], h = 3, look = "stone" }) end
end
for _, p in pillars({
	{ "a1", 0, 94.5 }, { "a2", 5, 82.5 }, { "a3", 0, 70.5 },
	{ "b1", 0, 11.5 }, { "b2", -7, 0 }, { "b3", 0, -12 }, { "b4", 6, -25 },
	{ "c1", 0, -85.5 }, { "c2", -4, -97.5 }, { "d1", 0, -142.5 }, { "d2", 6, -154.5 }, { "d3", 0, -166.5 },
}) do table.insert(bridgeSolids, p) end
local function over(x: number, z: number, points: { { number } }, r: number): any
	local route = {}
	for _, p in points do table.insert(route, { x = p[1], y = TOP, z = p[2] }) end
	return { route = route, reach = { x = x, y = TOP, z = z, r = r } }
end
local function raise(objective: string, hint: string, order: { string }, at: { any }, more: any): any
	local s: any = { objective = objective, hint = hint, order = order, checkpoint = true, at = at, solve = Parts.inOrder(order), start = function(stage: any) Parts.arrive(stage, at) end, each = Parts.dig }
	for k, v in more do s[k] = v end
	return s
end
local function cross(points: { { number } }, more: any?): any
	local last = points[#points]
	local s = over(last[1], last[2], points, 9)
	s.objective = "story.Earth2.cross"
	for k, v in more or {} do s[k] = v end
	return s
end
local function ledge(z: number): { any } return { { x = 0, y = TOP, z = z }, { x = 5, y = TOP, z = z } } end
local bridge = {
	id = "Earth2", temple = "Earth", index = 2, kind = "puzzle", name = "story.Earth2.name", map = "Earth/BrokenBridge", sky = "day", bottom = 12, reach = 220, goal = {}, lines = {},
	start = ledge(140), reward = reward(300), solids = bridgeSolids,
	devices = {
		plate("p1", 14, 116, "a1", "1"), plate("p2", -14, 126, "a2", "2"), plate("p3", 8, 134, "a3", "3"),
		plate("q1", -14, 34, "b1", "sun"), plate("q2", 13, 48, "b2", "leaf"), plate("q3", 14, 30, "b3", "wave"), plate("q4", -12, 52, "b4", "peak"),
		plate("r1", 13, -48, "c1", "1"), plate("r2", -13, -64, "c2", "2"),
		plate("s1", 12, -112, "d1", "wave"), plate("s2", -11, -128, "d2", "peak"), plate("s3", -12, -113, "d3", "sun"),
	},
	steps = {
		{ objective = "story.Earth2.0", say = { "story.Earth2.a" }, spawns = { { x = -10, y = TOP, z = 112 }, { x = 10, y = TOP, z = 112 } }, waves = { { { kind = "Brawler", count = 1 }, { kind = "Dancer", count = 1 } } } },
		-- Notches count the order.
		raise("story.Earth2.1", "story.Earth2.hint1", { "p1", "p2", "p3" }, ledge(140), { say = { "story.Earth2.b", "story.Earth2.c" }, stream = { of = { { kind = "Burrower" } }, alive = 1, every = 16, first = 9 }, spawns = ledge(126) }),
		cross({ { 0, 106 }, { 0, 94.5 }, { 5, 82.5 }, { 0, 70.5 }, { 0, 56 } }),
		{ objective = "story.Earth2.2", say = { "story.Earth2.d" }, checkpoint = true, at = ledge(54), start = function(stage: any) Parts.arrive(stage, ledge(54)) end, each = function(stage: any) Parts.behind(stage, { "a1", "a2", "a3" }) end, spawns = { { x = -12, y = TOP, z = 28 }, { x = 12, y = TOP, z = 28 }, { x = 0, y = TOP, z = 26 } },
			waves = { { { kind = "Thrower", count = 2 }, { kind = "Brawler", count = 1 } }, { { kind = "Warden", count = 1 }, { kind = "Thrower", count = 1 } } } },
		-- The order is carved over the gap.
		raise("story.Earth2.3", "story.Earth2.hint2", { "q1", "q2", "q3", "q4" }, ledge(54), { say = { "story.Earth2.e" }, stream = { of = { { kind = "Burrower" } }, alive = 1, every = 12, first = 5 }, spawns = ledge(41) }),
		cross({ { 0, 23 }, { 0, 11.5 }, { -7, 0 }, { 0, -12 }, { 6, -25 }, { 4, -42 } }),
		{ objective = "story.Earth2.4", say = { "story.Earth2.f" }, checkpoint = true, at = ledge(-44), start = function(stage: any) Parts.arrive(stage, ledge(-44)) end, each = function(stage: any) Parts.behind(stage, { "b1", "b2", "b3", "b4" }) end, spawns = { { x = -12, y = TOP, z = -70 }, { x = 12, y = TOP, z = -70 } },
			waves = { { { kind = "Dancer", count = 2 }, { kind = "Warden", count = 1 } } } },
		-- First to the small rock in the middle, and from there the rest of the way.
		raise("story.Earth2.5", "story.Earth2.hint1", { "r1", "r2" }, ledge(-44), { stream = { of = { { kind = "Burrower" } }, alive = 2, every = 9, first = 3 }, spawns = ledge(-57) }),
		cross({ { 0, -75 }, { 0, -85.5 }, { -4, -97.5 }, { 0, -114 } }),
		raise("story.Earth2.6", "story.Earth2.hint2", { "s1", "s2", "s3" }, ledge(-116), { each = function(stage: any) Parts.dig(stage); Parts.behind(stage, { "c1", "c2" }) end, say = { "story.Earth2.g" }, stream = { of = { { kind = "Burrower" } }, alive = 2, every = 9, first = 4 }, spawns = ledge(-120) }),
		cross({ { 0, -132 }, { 0, -142.5 }, { 6, -154.5 }, { 0, -166.5 }, { 0, -190 } }, { after = { "story.Earth2.h" } }),
	},
}

---------------------------------------------------------------- 3. The Mine Cart
local PIT = 190 -- height of the first halt
local legs = {
	Parts.track(48, function(k) return math.sin(k * 11) * 90 * math.min(1, k * 6) * math.min(1, (1 - k) * 6), PIT - 40 * k, 180 - 1300 * k end),
	Parts.track(48, function(k) return 60 * math.min(1, k * 8) + math.sin(k * 14) * 80 * math.min(1, k * 6) * math.min(1, (1 - k) * 6) - 60 * math.max(0, k * 8 - 7), PIT - 40 - 40 * k, -1180 - 1400 * k end),
	Parts.track(50, function(k) return math.sin(k * 17) * 100 * math.min(1, k * 6) * math.min(1, (1 - k) * 6), PIT - 80 - 50 * k, -2640 - 1500 * k end),
	Parts.track(44, function(k) return math.sin(k * 13) * -80 * math.min(1, k * 6) * math.min(1, (1 - k) * 6), PIT - 130 - 40 * k, -4199 - 1340 * k end),
}
local function halt(y: number, z: number): any return { x = 0, y = y, z = z, w = 52, d = 60, h = 8, look = "wood" } end
local HALTS = { halt(PIT, 210), halt(PIT - 40, -1149), halt(PIT - 80, -2610), halt(PIT - 130, -4169), halt(PIT - 170, -5568) }
local function platform(i: number, z: number): { any } local h = HALTS[i]; return { { x = -4, y = h.y, z = h.z + z }, { x = 4, y = h.y, z = h.z + z } } end
local function sides(i: number): { any } local h = HALTS[i]; return { { x = -20, y = h.y, z = h.z - 8 }, { x = 20, y = h.y, z = h.z - 8 }, { x = -20, y = h.y, z = h.z + 12 }, { x = 20, y = h.y, z = h.z + 12 } } end
local function onHalt(i: number): (any) -> () return function(stage) Parts.arrive(stage, platform(i, 12)) end end
local function ride(i: number, speed: number, first: number, list: { any }, more: any): any
	local s: any = { objective = "story.Earth3.ride", hint = "story.Earth3.hint", checkpoint = true, at = platform(i, -20), route = legs[i], ride = { speed = speed, half = 6, damage = 12, look = "cart", obstacles = Parts.obstacles(first, 6, list) }, start = function(stage: any) Parts.arrive(stage, platform(i, -20)) end }
	for k, v in more do s[k] = v end
	return s
end
-- The switches: each lever turns two of them, and the way is free when all three lamps burn.
local LEVERS: { [string]: { string } } = { lever1 = { "lamp1", "lamp2" }, lever2 = { "lamp2", "lamp3" }, lever3 = { "lamp1", "lamp3" } }
local function lamps(stage: any): boolean return stage:on("lamp1") and stage:on("lamp2") and stage:on("lamp3") end
local h2, h3, h4 = HALTS[2], HALTS[3], HALTS[4]
-- The signal chimes: they play a tune, you play it back. Three tunes, each one note longer.
local TUNES = { { 1, 3, 2 }, { 2, 2, 3, 1 }, { 3, 1, 2, 1, 3 } }
local CHIMES = { "chime1", "chime2", "chime3" }
local function listen(stage: any) stage.data.tune = { n = 1, at = 0, heard = 0, t = 1.5 } end
local function play(stage: any, dt: number)
	local d = stage.data.tune
	if d.off then d.off -= dt; if d.off <= 0 then d.off = nil; for _, id in CHIMES do stage:set(id, false) end end; return end
	if d.n > #TUNES or d.heard == #TUNES[d.n] then return end
	d.t -= dt
	if d.t > 0 then return end
	d.heard += 1
	stage:set("chime" .. TUNES[d.n][d.heard], true)
	d.off, d.t = 0.55, 0.3
end
local function answer(stage: any, c: any)
	local d = stage.data.tune
	if not d or d.n > #TUNES or string.sub(c.id, 1, 5) ~= "chime" then return end
	if d.heard < #TUNES[d.n] then stage:set(c.id, false); return end -- still playing
	d.off = 0.3
	if c.id == "chime" .. TUNES[d.n][d.at + 1] then
		d.at += 1
		if d.at == #TUNES[d.n] then d.n += 1; d.at, d.heard, d.t = 0, 0, 1.6 end
	else
		d.at, d.heard, d.t = 0, 0, 1.6 -- wrong: it plays again
		if not d.told then d.told = true; stage:line("story.Earth3.wrong") end
	end
end
local cart = {
	id = "Earth3", temple = "Earth", index = 3, kind = "run", name = "story.Earth3.name", map = "Earth/MineCart", sky = "cave", bottom = 5, reach = 6000, goal = {}, lines = {},
	start = platform(1, 16), reward = reward(300), solids = HALTS,
	devices = {
		{ id = "brake", kind = "lever", x = 6, y = PIT, z = 190 },
		{ id = "lever1", kind = "lever", x = -14, y = h2.y, z = h2.z - 14, toggle = true }, { id = "lever2", kind = "lever", x = 0, y = h2.y, z = h2.z - 6, toggle = true }, { id = "lever3", kind = "lever", x = 14, y = h2.y, z = h2.z - 14, toggle = true },
		{ id = "lamp1", kind = "lantern", x = -10, y = h2.y, z = h2.z - 27, by = "none" }, { id = "lamp2", kind = "lantern", x = 0, y = h2.y, z = h2.z - 27, by = "none", on = true }, { id = "lamp3", kind = "lantern", x = 10, y = h2.y, z = h2.z - 27, by = "none" },
		{ id = "wheel", kind = "wheel", x = 0, y = h3.y, z = h3.z - 16, radius = 2 },
		{ id = "chime1", kind = "chime", x = -12, y = h4.y, z = h4.z - 12 }, { id = "chime2", kind = "chime", x = 0, y = h4.y, z = h4.z - 18 }, { id = "chime3", kind = "chime", x = 12, y = h4.y, z = h4.z - 12 },
	},
	steps = {
		{ objective = "story.Earth3.1", say = { "story.Earth3.a", "story.Earth3.b" }, spawns = sides(1), waves = { { { kind = "Brawler", count = 2 } } } },
		{ objective = "story.Earth3.2", all = { "brake" }, solve = function() return { x = 6, z = 190, act = "strike" } end },
		-- One kind of danger at a time, then mixed.
		ride(1, 30, 90, {
			{ 0, "beam" }, { 60, "beam" }, { 60, "rock", -1 }, { 55, "rock", 1 }, { 65, "gap" }, { 60, "gap" }, { 60, "beam" }, { 50, "rock", -1 }, { 50, "rock", 1 }, { 55, "beam" }, { 50, "gap" }, { 50, "rock", 0 }, { 50, "beam" }, { 45, "gap" },
			{ 55, "rock", 1 }, { 45, "beam" }, { 45, "rock", -1 }, { 45, "gap" }, { 50, "beam" }, { 45, "rock", 0 }, { 45, "gap" }, { 45, "beam" }, { 45, "rock", 1 }, { 45, "gap" },
		}, { say = { "story.Earth3.c" }, after = { "story.Earth3.d" } }),
		{ objective = "story.Earth3.3", say = { "story.Earth3.e" }, checkpoint = true, at = platform(2, 12), start = onHalt(2), spawns = sides(2), waves = { { { kind = "Thrower", count = 1 }, { kind = "Dancer", count = 1 } }, { { kind = "Warden", count = 1 }, { kind = "Brawler", count = 1 } } } },
		{ objective = "story.Earth3.4", say = { "story.Earth3.f" }, hint = "story.Earth3.hint2", checkpoint = true, at = platform(2, 12), solved = lamps,
			used = function(stage: any, d: any)
				for _, id in LEVERS[d.id] or {} do stage:set(id, not stage:on(id)) end
			end,
			solve = function(stage: any, me: any): any
				-- Lamps 1 and 2, then 2 and 3, and so on: strike the lever whose two lamps are both wrong, else any that turns one.
				if lamps(stage) then return nil end
				local look = Parts.think(stage, me, "levers", 12)
				if look then return look end
				for _, id in { "lever1", "lever2", "lever3" } do
					local a, b = LEVERS[id][1], LEVERS[id][2]
					if not stage:on(a) and not stage:on(b) then local d = stage.byId[id]; return { x = d.x, z = d.z, act = "strike" } end
				end
				local d = stage.byId.lever1
				return { x = d.x, z = d.z, act = "strike" }
			end },
		ride(2, 34, 80, {
			{ 0, "rock", 1 }, { 50, "beam" }, { 45, "gap" }, { 50, "rock", -1 }, { 90, "beam" }, { 45, "rock", 0 }, { 45, "gap" }, { 50, "rock", 1 }, { 40, "beam" }, { 95, "rock", -1 }, { 45, "gap" }, { 42, "beam" }, { 42, "rock", 1 }, { 42, "gap" },
			{ 95, "beam" }, { 42, "rock", 0 }, { 42, "beam" }, { 42, "rock", -1 }, { 42, "gap" }, { 42, "beam" }, { 80, "rock", 1 }, { 42, "gap" }, { 42, "beam" }, { 42, "rock", -1 }, { 42, "gap" },
		}, { say = { "story.Earth3.g" }, boarders = { { kind = "Brawler", s = 235, side = -3 }, { kind = "Brawler", s = 465, side = 3 }, { kind = "Dancer", s = 740, side = -3 }, { kind = "Brawler", s = 755, side = 3 }, { kind = "Dancer", s = 1050, side = 0 } } }),
		-- The lift: wind the wheel up while they come. Left alone it runs back.
		{ objective = "story.Earth3.5", say = { "story.Earth3.h" }, hint = "story.Earth3.hint3", checkpoint = true, at = platform(3, 12), spawns = sides(3), stream = { of = { { kind = "Brawler" }, { kind = "Thrower" }, { kind = "Dancer" } }, alive = 2, every = 7, first = 4 },
			start = function(stage: any) onHalt(3)(stage); stage.data.wound = 0; stage.data.idle = 0 end,
			used = function(stage: any, d: any)
				if d.id ~= "wheel" then return end
				stage:set("wheel", false)
				stage.data.wound = math.min(24, stage.data.wound + 1)
				stage.data.idle = 0
				stage:set("wheel", false, stage.data.wound / 24)
			end,
			each = function(stage: any, dt: number)
				local d = stage.data
				d.idle += dt
				if d.idle > 6 and d.wound > 0 then d.idle = 4; d.wound -= 1; stage:set("wheel", false, d.wound / 24) end
			end,
			solved = function(stage: any): boolean return stage.data.wound >= 24 end,
			solve = function() return { x = 0, z = h3.z - 16, act = "strike" } end },
		ride(3, 40, 90, {
			{ 0, "beam" }, { 48, "rock", -1 }, { 46, "gap" }, { 46, "rock", 1 }, { 46, "beam" }, { 44, "rock", 0 }, { 44, "gap" }, { 44, "beam" }, { 44, "rock", 1 }, { 42, "rock", -1 }, { 44, "gap" }, { 44, "beam" }, { 90, "rock", 0 }, { 42, "gap" }, { 42, "rock", 1 },
			{ 42, "beam" }, { 42, "gap" }, { 42, "rock", -1 }, { 42, "beam" }, { 42, "rock", 0 }, { 90, "gap" }, { 42, "beam" }, { 42, "rock", 1 }, { 42, "gap" }, { 40, "rock", -1 }, { 40, "beam" }, { 40, "gap" }, { 42, "beam" },
		}, { say = { "story.Earth3.k" }, boarders = { { kind = "Dancer", s = 600, side = 3 }, { kind = "Brawler", s = 615, side = -3 }, { kind = "Brawler", s = 1010, side = 0 } } }),
		{ objective = "story.Earth3.6", say = { "story.Earth3.l" }, hint = "story.Earth3.hint4", checkpoint = true, at = platform(4, 12), start = function(stage: any) onHalt(4)(stage); listen(stage) end, each = play, used = answer,
			solved = function(stage: any): boolean return stage.data.tune.n > #TUNES and not stage.data.tune.off end,
			solve = function(stage: any, me: any): any
				local d = stage.data.tune
				if d.off or d.n > #TUNES or d.heard < #TUNES[d.n] then return { x = 0, z = h4.z - 4, act = "stand" } end
				local c = stage.byId["chime" .. TUNES[d.n][d.at + 1]]
				return { x = c.x, z = c.z, act = "strike" }
			end },
		-- The old points: rock lies on two of the three lanes, so choose yours early.
		ride(4, 32, 90, {
			{ 0, "rock", -1 }, { 0, "rock", 0 }, { 70, "rock", 1 }, { 0, "rock", 0 }, { 66, "beam" }, { 50, "rock", -1 }, { 0, "rock", 1 }, { 62, "rock", 1 }, { 0, "rock", 0 }, { 44, "gap" }, { 60, "rock", -1 }, { 0, "rock", 0 }, { 40, "beam" }, { 60, "rock", -1 }, { 0, "rock", 1 }, { 36, "gap" }, { 36, "beam" },
			{ 62, "rock", 1 }, { 0, "rock", 0 }, { 62, "rock", -1 }, { 0, "rock", 0 }, { 38, "gap" }, { 60, "rock", -1 }, { 0, "rock", 1 }, { 34, "beam" }, { 34, "gap" }, { 60, "rock", 1 }, { 0, "rock", 0 }, { 60, "rock", -1 }, { 0, "rock", 0 }, { 40, "beam" },
		}, { say = { "story.Earth3.i" }, after = { "story.Earth3.j" } }),
	},
}

---------------------------------------------------------------- 4. The Maze Keeper
local MAZE = {
	{ "v1.1", "v1.2", "h2.2", "v3.1", "h4.1", "h5.2", "v5.3", "h1.3", "v2.4", "h3.3", "v4.3", "h4.4", "v1.5", "h2.5", "v3.5", "h5.4", "v5.6", "h6.5", "h3.4" },
	{ "h1.1", "v2.1", "h3.2", "v4.1", "v5.2", "h6.2", "v1.3", "h2.3", "v3.3", "h5.3", "v4.4", "h1.4", "v2.5", "h3.5", "h4.5", "v5.5", "v3.6", "v1.6", "h4.2" },
}
-- With the Keeper inside there is more room, and walls stand alone.
local DEN = {
	{ "v2.2", "h2.2", "v4.2", "h5.2", "v2.5", "h2.4", "v4.5", "h5.4", "v3.3", "h1.3", "h6.3" },
	{ "h3.1", "h4.1", "v1.3", "v5.3", "h3.3", "h4.3", "v1.4", "v5.4", "h3.5", "h4.5", "v3.6" },
}
local GONGS = { "gong1", "gong2", "gong3", "gong4" }
local HEADS = { "head1", "head2", "head3" }
local heads: { any } = {}
local keeperSolids = Parts.maze({ MAZE[1], MAZE[2], DEN[1], DEN[2] })
for i, c in { { 5, 5 }, { 2, 4 }, { 4, 1 } } do
	table.insert(heads, { id = HEADS[i], kind = "none", x = Parts.mid(c[1]), z = Parts.mid(c[2]), radius = 2 })
	table.insert(keeperSolids, { id = HEADS[i], stays = true, off = true, x = Parts.mid(c[1]), y = 8, z = Parts.mid(c[2]), w = 2.4, d = 2.4, h = 8, look = "hush" })
end
local DEEP = { "deep4", "deep3", "deep2", "deep1" }
local function through(x: number, z: number): (any, any) -> any
	return function(stage: any, me: any): any
		local p = Parts.way(stage, me.x, me.z, x, z)
		return if p then { x = p.x, z = p.z, act = "stand" } else { x = me.x, z = me.z, act = "stand" }
	end
end
-- For the test player: to the next silent gong.
local function ring(list: { string }): (any, any) -> any
	return function(stage: any, me: any): any
		for _, id in list do
			local d = stage.byId[id]
			if d.on then continue end
			local far = Parts.dist(me.x, me.z, d.x, d.z)
			local k = math.max(0, 1 - 4 / math.max(far, 1)) -- up to the thing, not into it
			if far < 16 and (far < 5 or Parts.sees(stage, me.x, me.z, me.x + (d.x - me.x) * k, me.z + (d.z - me.z) * k)) then return { x = d.x, z = d.z, act = "strike" } end
			return through(d.x, d.z)(stage, me)
		end
		return nil
	end
end
local keeper = {
	id = "Earth4", temple = "Earth", index = 4, kind = "midboss", name = "story.Earth4.name", map = "Earth/Maze", sky = "dusk", ground = function() return "Stone" end, goal = {}, lines = {},
	start = { { x = Parts.mid(1), z = Parts.mid(6) }, { x = Parts.mid(1) + 4, z = Parts.mid(6) } }, reward = reward(600, "KeeperStand"),
	solids = keeperSolids,
	devices = { { id = "gong1", kind = "bell", x = Parts.mid(6), z = Parts.mid(6) }, { id = "gong2", kind = "bell", x = Parts.mid(3), z = Parts.mid(3) }, { id = "gong3", kind = "bell", x = Parts.mid(6), z = Parts.mid(1) }, { id = "gong4", kind = "bell", x = Parts.mid(1), z = Parts.mid(2) },
		{ id = "deep1", kind = "bell", x = Parts.mid(4), z = Parts.mid(6), time = 55 }, { id = "deep2", kind = "bell", x = Parts.mid(5), z = Parts.mid(3), time = 55 }, { id = "deep3", kind = "bell", x = Parts.mid(2), z = Parts.mid(1), time = 55 }, { id = "deep4", kind = "bell", x = Parts.mid(1), z = Parts.mid(5), time = 55 }, heads[1], heads[2], heads[3] },
	steps = {
		-- Learn how the walls move before the Keeper wakes: ring four gongs in far corners of the maze.
		{ objective = "story.Earth4.1", say = { "story.Earth4.a", "story.Earth4.b" }, hint = "story.Earth4.hint0", all = GONGS, start = function(stage: any) Parts.wire(stage); stage.data.plan = nil end,
			each = function(stage: any) Parts.shift(stage, MAZE, 15) end,
			stream = { of = { { kind = "Brawler" }, { kind = "Dancer" } }, alive = 1, every = 14, first = 6 },
			solve = ring(GONGS) },
		-- The three deep ones die away. All of them have to sound at the same time.
		{ objective = "story.Earth4.3", say = { "story.Earth4.f" }, hint = "story.Earth4.hint4", checkpoint = true, at = { { x = Parts.mid(6), z = Parts.mid(6) - 4 }, { x = Parts.mid(6) - 4, z = Parts.mid(6) } }, all = DEEP, start = function(stage: any) for _, id in DEEP do stage:set(id, false) end; Parts.wire(stage); stage.data.plan = nil end,
			each = function(stage: any) Parts.shift(stage, MAZE, 15) end,
			stream = { of = { { kind = "Dancer" }, { kind = "Brawler" } }, alive = 1, every = 24, first = 8 }, spawns = { { x = Parts.mid(3), z = Parts.mid(4) }, { x = Parts.mid(4), z = Parts.mid(2) } },
			solve = ring(DEEP) },
		-- Three heads turn and strike where they look. The moving walls are the cover: the same dance the Keeper asks for.
		{ objective = "story.Earth4.4", say = { "story.Earth4.g" }, hint = "story.Earth4.hint5", checkpoint = true, at = { { x = Parts.mid(1), z = Parts.mid(6) }, { x = Parts.mid(1) + 4, z = Parts.mid(6) } }, all = HEADS, start = function(stage: any) Parts.wire(stage); Parts.stand(stage, HEADS); stage.data.plan = nil end,
			each = function(stage: any) Parts.shift(stage, MAZE, 15) end, hazards = phase(2.6, { Parts.gaze(HEADS) }),
			stream = { of = { { kind = "Brawler" }, { kind = "Thrower" } }, alive = 1, every = 18, first = 9 }, spawns = { { x = Parts.mid(3), z = Parts.mid(3) }, { x = Parts.mid(6), z = Parts.mid(1) } },
			used = Parts.beat(HEADS, 12, "story.Earth4.h"), solve = ring(HEADS), done = function(stage: any) for _, id in HEADS do stage:solid(id, false) end end, after = { "story.Earth4.c" } },
		{ objective = "story.Earth4.2", say = { "story.Earth4.d" }, at = { { x = Parts.mid(3), z = Parts.mid(6) }, { x = Parts.mid(4), z = Parts.mid(6) } }, boss = Bosses.Keeper,
			start = function(stage: any) Parts.wire(stage); stage.data.plan = nil end,
			each = function(stage: any, dt: number)
				local f = stage.boss.f
				Parts.shift(stage, DEN, 15, function(x: number, z: number): boolean return math.abs(x - f.x) < 12 and math.abs(z - f.z) < 12 end) -- the Keeper holds down a wall it stands on
				Bosses.keep(stage, dt)
			end,
			solve = Bosses.behind, after = { "story.Earth4.e" } },
	},
}

---------------------------------------------------------------- 5. King of the Mesa
local MESA = 64
local climb = Parts.path(0, 24, 214, 20, 14, "sand")
-- Across the needles first, with rock coming down from the top, then up the side.
climb:go(4, 1, -14, 8, 8):go(-6, 1, -12, 8, 8):go(5, 2, -12, 8, 8, { crumble = 1.4 }):go(5, -1, -12, 9, 9, { spot = true }):go(-7, 1, -12, 8, 8, { move = { x = 7, time = 4.6 } }):go(-4, -2, -12, 8, 8, { crumble = 1.4 }):go(3, -2, -12, 8, 8):go(0, 0, -16, 18, 14, { spot = true })
climb:go(12, 4, -11, 9, 9):go(12, 4, -10, 9, 9):go(6, 5, -12, 9, 9, { spot = true }):go(-3, 5, -13, 8, 8):go(-13, 4, -7, 9, 9):go(-13, 3, 2, 9, 9, { spot = true }):go(-11, 4, -7, 8, 8):go(-3, 5, -12, 8, 8):go(10, 4, -6, 9, 7)
local mesaRoute, mesaSpots = climb:cut()
table.insert(mesaRoute, { x = 0, y = MESA, z = 24 })
local mesaSolids: { any } = { { x = 0, y = MESA, z = 0, w = 38, d = 38, h = 40, look = "sand" } }
local CLIMB: { string } = {}
for i, s in climb.solids do s.id = "climb" .. i; table.insert(CLIMB, s.id); table.insert(mesaSolids, s) end
-- The rim, eight pieces that break away.
for i, r in { { 0, 24.5, 38, 11 }, { 24.5, 0, 11, 38 }, { 0, -24.5, 38, 11 }, { -24.5, 0, 11, 38 }, { 24.5, 24.5, 11, 11 }, { 24.5, -24.5, 11, 11 }, { -24.5, -24.5, 11, 11 }, { -24.5, 24.5, 11, 11 } } do
	table.insert(mesaSolids, { id = "rim" .. i, x = r[1], y = MESA, z = r[2], w = r[3], d = r[4], h = 14, look = "sand" })
end
local RIM = { { x = -24, y = MESA, z = -24 }, { x = 24, y = MESA, z = -24 }, { x = -24, y = MESA, z = 24 }, { x = 24, y = MESA, z = 24 }, { x = 0, y = MESA, z = -25 } }
local CORE = { { x = -15, y = MESA, z = -15 }, { x = 15, y = MESA, z = -15 }, { x = -15, y = MESA, z = 15 }, { x = 15, y = MESA, z = 15 } }
local TOPSIDE = { { x = 0, y = MESA, z = 6 }, { x = 5, y = MESA, z = 6 } }
local DRUMS = { "drum1", "drum2", "drum3" }
local drums: { any } = {}
for i, p in { { -22, -8 }, { 22, -8 }, { 0, 23 } } do
	table.insert(mesaSolids, { id = DRUMS[i], off = true, x = p[1], y = MESA + 5, z = p[2], w = 5, d = 5, h = 5, look = "hush" })
	table.insert(drums, { id = DRUMS[i], kind = "none", x = p[1], y = MESA, z = p[2], radius = 3 })
end
-- Their rushes carry further up here: every one of them wants you over the edge.
local function shove(stage: any)
	for _, e in stage.foes do
		if e.shoves or not e.pattern then continue end
		e.shoves = true
		local p = e.pattern.def.phases[1]
		local list = {}
		for _, a in p.attacks do local x = table.clone(a); x.knock = { push = 62, lift = 16, stun = 0.6 }; table.insert(list, x) end
		e.pattern.def.phases[1] = { untilHealth = 0, rest = p.rest, attacks = list }
	end
end
local TREMOR: any = { id = "Tremor", aim = "centre", hit = { kind = "ring", range = 34, width = 2, inner = 3 }, active = 1.3, delay = 1.2, opening = 0, damage = 8, jump = true, guard = "no", element = "Earth", knock = { push = 58, lift = 18, stun = 0.5 } }
local mesa = {
	id = "Earth5", temple = "Earth", index = 5, kind = "fight", name = "story.Earth5.name", map = "Earth/Mesa", sky = "evening", bottom = 10, reach = 235, goal = {}, lines = {},
	start = { { x = 0, y = 24, z = 216 }, { x = 5, y = 24, z = 216 } }, reward = reward(300), solids = mesaSolids, devices = drums,
	steps = {
		{ objective = "story.Earth5.1", say = { "story.Earth5.a" }, route = mesaRoute, spots = mesaSpots, hazards = phase(3.4, { Parts.rock({ hit = { kind = "circle", range = 0, radius = 4 }, damage = 8, delay = 1.5 }) }), reach = { x = 0, y = MESA, z = 18, r = 10 } },
		{ objective = "story.Earth5.2", say = { "story.Earth5.b", "story.Earth5.c" }, hint = "story.Earth5.hint", checkpoint = true, at = TOPSIDE, start = function(stage: any) Parts.arrive(stage, TOPSIDE); for i = 1, 8 do stage:solid("rim" .. i, true) end end,
			hold = { x = 0, z = 0, r = 13, time = 75 }, spawns = RIM, stream = { of = { { kind = "Brawler" }, { kind = "Dancer" }, { kind = "Brawler" }, { kind = "Thrower" } }, alive = 3, every = 4 }, each = function(stage: any) shove(stage); Parts.behind(stage, CLIMB) end },
		-- Three drums call them up here. Break the drums and the calling stops.
		{ objective = "story.Earth5.6", say = { "story.Earth5.g" }, hint = "story.Earth5.hint3", checkpoint = true, at = TOPSIDE, all = DRUMS, spawns = RIM, stream = { of = { { kind = "Warden" }, { kind = "Thrower" }, { kind = "Dancer" } }, alive = 3, every = 5 }, each = shove,
			start = function(stage: any) Parts.arrive(stage, TOPSIDE); for i = 1, 8 do stage:solid("rim" .. i, true) end; Parts.stand(stage, DRUMS) end, used = Parts.beat(DRUMS, 9, "story.Earth5.h"), solve = Parts.nearest(DRUMS),
			done = function(stage: any) for _, id in DRUMS do stage:solid(id, false) end end },
		-- The second half: the rim goes, piece by piece, and the rock itself shakes.
		{ objective = "story.Earth5.3", say = { "story.Earth5.d" }, hint = "story.Earth5.hint2", checkpoint = true, at = TOPSIDE, start = function(stage: any) Parts.arrive(stage, TOPSIDE); stage.data.gone = 0; for i = 1, 8 do stage:solid("rim" .. i, true) end end,
			hold = { x = 0, z = 0, r = 13, time = 75 }, spawns = CORE, stream = { of = { { kind = "Brawler" }, { kind = "Warden" }, { kind = "Burrower" }, { kind = "Dancer" } }, alive = 3, every = 4 }, hazards = phase(7, { TREMOR }),
			each = function(stage: any)
				shove(stage)
				local d = stage.data
				if d.gone < 8 and stage.held > 4 + d.gone * 8 then
					d.gone += 1
					local i = d.gone
					for _, s in stage.chapter.solids do
						if s.id == "rim" .. i then stage:blast(s.x, s.z, 7, { id = "Crumble", delay = 2, damage = 0.1, on = { land = function() stage:solid("rim" .. i, false) end } }) end
					end
				end
			end },
		{ objective = "story.Earth5.4", say = { "story.Earth5.e" }, hint = "story.Earth1.hint2", checkpoint = true, at = TOPSIDE, spawns = CORE, waves = { { { kind = "Sentinel", count = 1 }, { kind = "Thrower", count = 1 } } }, each = shove, after = { "story.Earth5.f" } },
	},
}

---------------------------------------------------------------- 6. The Weighing Hall
-- Three rooms in a row, each behind a door that a scale opens.
local GRAVEL2 = { -6, 12, -20, 20 }
local GRAVEL3 = { { -57, 57, -36, -31 } }
local ROOMS: { any } = {
	{ -57, 57, 21, 57, balls = { "ball1" }, scales = { "scale1" } },
	{ -57, 57, -19, 19, balls = { "ball2", "ball3" }, scales = { "scale2", "scale3" }, gravel = { GRAVEL2 }, wet = "sluice2", posts = { { 22, 6, 3 } } },
	{ -57, 57, -57, -21, balls = { "ball4", "ball5", "ball6" }, scales = { "scale4", "scale5", "scale6" }, gravel = { { -20, -4, -57, -21 }, { 24, 34, -57, -21 } }, wet = "sluice3", posts = { { 10, -39, 3 } } },
}
-- When a room's scales are full, more boulders come up and one great scale wants an exact weight: big 2, small 1.
local EXACT: { any } = {
	{ -57, 57, -19, 19, balls = { "ball7", "ball8", "ball9" }, scales = { "great1" }, gravel = { GRAVEL2 }, wet = "sluice2", posts = { { 22, 6, 3 } } },
	{ -57, 57, -57, -21, balls = { "ballA", "ballB", "ballC", "ballD", "ballF" }, scales = { "great2", "great3" }, gravel = { { -20, -4, -57, -21 }, { 24, 34, -57, -21 } }, wet = "sluice3", posts = { { 10, -39, 3 } } },
}
local HOMES: { [string]: { number } } = {
	ballE = { -30, 34 }, ball7 = { 46, 9 }, ball8 = { 34, 10 }, ball9 = { 48, -2 }, ballA = { -26, -50 }, ballB = { -50, -30 }, ballC = { -28, -30 }, ballD = { 4, -26 }, ballF = { 14, -50 }, ball1 = { -34, 44 }, ball2 = { -44, -8 }, ball3 = { -44, 8 }, ball4 = { -36, -30 }, ball5 = { -44, -46 }, ball6 = { 2, -47 } }
local function ball(id: string, big: boolean): any return { id = id, kind = "ball", x = HOMES[id][1], z = HOMES[id][2], radius = if big then 3.2 else 2.2, weight = if big then "big" else "small" } end
local function scale(id: string, x: number, z: number, weight: string): any return { id = id, kind = "scale", x = x, z = z, radius = 4, by = "none", weight = weight } end
-- One of the later boulders: under the floor until its stage begins.
local function later(id: string, big: boolean): any local b = ball(id, big); b.y = -40; return b end
local function great(id: string, x: number, z: number, need: number): any local s = scale(id, x, z, "exact"); s.need, s.y = need, -40; return s end
local hallSolids: { any } = {}
for i, z in { 20, -20 } do
	for _, s in { -1, 1 } do table.insert(hallSolids, { x = s * 33.5, y = 18, z = z, w = 53, d = 2, h = 18, look = "stone" }) end
	table.insert(hallSolids, { id = "door" .. i, x = 0, y = 15, z = z, w = 14, d = 1.6, h = 15, look = "slate" })
end
table.insert(hallSolids, { id = "door3", x = 0, y = 15, z = -57.5, w = 14, d = 1.6, h = 15, look = "slate" })
for _, r in ROOMS do for _, p in r.posts or {} do table.insert(hallSolids, { x = p[1], y = 18, z = p[2], w = 5, d = 5, h = 18, look = "stone" }) end end
local function weigh(i: number, at: { any }, pairs_: { any }, more: any): any
	local room = ROOMS[i]
	local s: any = {
		objective = "story.Earth6." .. i, checkpoint = true, at = at, all = room.scales, hint = "story.Earth6.hint" .. i,
		start = function(stage: any) Parts.arrive(stage, at); Parts.wire(stage); Parts.lay(stage, room, HOMES) end,
		used = Parts.push,
		each = function(stage: any, dt: number)
			Parts.roll(stage, room, dt)
			-- While the sluice is open its room is wet.
			if room.wet and stage.since % 0.5 < dt then
				local wet = stage:on(room.wet)
				local a = stage.fight.arena
				for n, c in a.cells do
					local x, z = a:centre(n)
					if z > room[3] and z < room[4] and c.wet ~= (if wet then 0.35 else 0) then c.wet = if wet then 0.35 else 0; a.dirty[n] = true end
				end
			end
		end,
		solve = function(stage: any, me: any): any return Parts.shoot(stage, me, room, pairs_) end,
		done = function(stage: any) if more.last then stage:solid("door" .. i, false) end end,
	}
	for k, v in more do s[k] = v end
	return s
end
-- The first room's second task: a pan that swings to and fro on a rail.
local SWING = { mid = 24, far = 15, z = 32, path = function(t: number): number return 24 + 15 * math.sin(t * 0.8) end }
local SWINGROOM: any = { -57, 57, 21, 57, balls = { "ballE" }, scales = { "swing" } }
local function swinging(): any
	local s = weigh(1, { { x = 0, z = 50 }, { x = 5, z = 50 } }, {}, { last = true, say = { "story.Earth6.j" }, stream = { of = { { kind = "Brawler" }, { kind = "Thrower" } }, alive = 1, every = 26, first = 14 }, spawns = { { x = -44, z = 46 }, { x = -44, z = 30 } } })
	s.objective, s.hint, s.all = "story.Earth6.swing", "story.Earth6.hint5", { "swing" }
	s.start = function(stage: any) Parts.arrive(stage, { { x = 0, z = 50 } }); Parts.wire(stage); Parts.lay(stage, SWINGROOM, HOMES) end
	s.each = function(stage: any, dt: number)
		local p = stage.byId.swing
		if not p.on then
			local x = SWING.path(stage.t)
			if math.floor(stage.t * 10) ~= math.floor((stage.t - dt) * 10) then stage:move("swing", x, SWING.z, 0) else p.x, p.y = x, 0 end
		end
		Parts.roll(stage, SWINGROOM, dt)
	end
	s.solve = function(stage: any, me: any): any return Parts.think(stage, me, "swing", 6) or Parts.lead(stage, me, "ballE", SWING, 44) end
	return s
end
local function exact(i: number, at: { any }, pairs_: { any }, more: any): any
	local s = weigh(i, at, pairs_, more)
	local room = EXACT[i - 1]
	local each = s.each
	s.objective, s.hint, s.all = "story.Earth6.great" .. i, "story.Earth6.hint4", room.scales
	s.start = function(stage: any)
		Parts.arrive(stage, at); Parts.wire(stage)
		for _, id in ROOMS[i].balls do stage.byId[id].done = true end
		for _, id in room.scales do local g = stage.byId[id]; g.load = 0; stage:set(id, false); stage:move(id, g.x, g.z, 0) end
		Parts.lay(stage, room, HOMES)
	end
	s.each = function(stage: any, dt: number) each(stage, dt); Parts.roll(stage, room, dt) end
	s.solve = function(stage: any, me: any): any return Parts.shoot(stage, me, room, pairs_) end
	return s
end
local hall = {
	id = "Earth6", temple = "Earth", index = 6, kind = "puzzle", name = "story.Earth6.name", map = "Earth/WeighingHall", sky = "cave", reach = 53, goal = {}, lines = {},
	ground = function(x: number, z: number): string
		local px, pz = (x - 15.5) * 4, (z - 15.5) * 4
		for _, r in ROOMS do for _, g in r.gravel or {} do if px > g[1] and px < g[2] and pz > g[3] and pz < g[4] then return "Sand" end end end
		return "Stone"
	end,
	start = { { x = 0, z = 50 }, { x = 5, z = 50 } }, reward = reward(300), solids = hallSolids,
	devices = {
		ball("ball1", false), scale("scale1", 26, 38, "small"),
		ball("ball2", false), ball("ball3", true), scale("scale2", 34, -8, "small"), scale("scale3", -14, 8, "big"), { id = "sluice2", kind = "lever", x = -50, z = 0, time = 14 },
		ball("ball4", true), ball("ball5", false), ball("ball6", false), scale("scale4", 14, -30, "big"), scale("scale5", 46, -48, "small"), scale("scale6", 16, -48, "small"), { id = "sluice3", kind = "lever", x = 6, z = -54, time = 20 },
		later("ballE", false), { id = "swing", kind = "scale", x = 24, y = -40, z = 32, radius = 4, by = "none", weight = "small" },
		later("ball7", true), later("ball8", true), later("ball9", false), great("great1", 18, -9, 3), later("ballA", true), later("ballB", true), later("ballC", false), later("ballD", false), later("ballF", true), great("great2", -39, -40, 5), great("great3", 44, -40, 3),
	},
	steps = {
		weigh(1, { { x = 0, z = 50 }, { x = 5, z = 50 } }, { { "ball1", "scale1" } }, { say = { "story.Earth6.a", "story.Earth6.b" }, stream = { of = { { kind = "Brawler" } }, alive = 1, every = 24, first = 12 }, spawns = { { x = 44, z = 46 }, { x = -44, z = 46 } } }),
		swinging(),
		weigh(2, { { x = 0, z = 15 }, { x = 5, z = 15 } }, { { "ball3", "scale3" }, { "ball2", "scale2" } }, { say = { "story.Earth6.c", "story.Earth6.d" }, stream = { of = { { kind = "Brawler" }, { kind = "Dancer" } }, alive = 1, every = 22, first = 14 }, spawns = { { x = 46, z = 10 }, { x = 46, z = -12 } } }),
		exact(2, { { x = 0, z = 0 }, { x = 5, z = 0 } }, { { "ball7", "great1" }, { "ball9", "great1" } }, { last = true, say = { "story.Earth6.g", "story.Earth6.h" }, stream = { of = { { kind = "Dancer" }, { kind = "Warden" } }, alive = 1, every = 22, first = 14 }, spawns = { { x = -46, z = 10 }, { x = -46, z = -12 } } }),
		weigh(3, { { x = 0, z = -25 }, { x = 5, z = -25 } }, { { "ball6", "scale6" }, { "ball4", "scale4" }, { "ball5", "scale5" } }, { say = { "story.Earth6.e" }, stream = { of = { { kind = "Dancer" }, { kind = "Thrower" }, { kind = "Warden" } }, alive = 1, every = 20, first = 14 }, spawns = { { x = 48, z = -30 }, { x = 48, z = -40 } } }),
		exact(3, { { x = 0, z = -30 }, { x = 5, z = -30 } }, { { "ballA", "great2" }, { "ballB", "great2" }, { "ballC", "great2" }, { "ballF", "great3" }, { "ballD", "great3" } }, { last = true, say = { "story.Earth6.i" }, stream = { of = { { kind = "Thrower" }, { kind = "Brawler" }, { kind = "Sentinel" } }, alive = 1, every = 22, first = 14 }, spawns = { { x = 48, z = -30 }, { x = 48, z = -40 } }, after = { "story.Earth6.f" } }),
	},
}

---------------------------------------------------------------- 7. The Burrower Queen
local nest: { any } = {}
for i, s in Bosses.ISLANDS do
	-- Three slabs make a rough round; the test of what is safe is the circle itself.
	for n = 0, 2 do table.insert(nest, { id = "island" .. i, x = s[1], y = 1.1, z = s[2], w = s[3] * 1.9, d = s[3] * 1.05, h = 3, turn = n * 60 + i * 17, look = "rock" }) end
end
-- Three leaning stones beside three holes. Only a Burrower's own jump is strong enough to bring one down.
local LEAN = { { -20, 28 }, { 20, 0 }, { -22, -20 } }
local STONES, stones = { "stone1", "stone2", "stone3" }, {} :: { any }
for i, p in LEAN do
	table.insert(nest, { id = STONES[i], x = p[1], y = 11, z = p[2], w = 4, d = 4, h = 11, look = "stone", off = true })
	table.insert(nest, { id = "plug" .. i, x = p[1], y = 0.9, z = p[2], w = 9, d = 9, h = 2, look = "stone", off = true, turn = 20 })
	table.insert(stones, { id = STONES[i], kind = "none", x = p[1], z = p[2], radius = 4, by = "none" })
end
local function topple(stage: any)
	for _, e in stage.foes do
		if e.kind ~= "Burrower" then continue end
		if e.hidden or e.f.state == "dead" then e.under = true; continue end
		if not e.under then continue end
		e.under = false
		for i, id in STONES do
			local d = stage.byId[id]
			if not d.on and Parts.dist(e.f.x, e.f.z, d.x, d.z) < 8.5 then
				stage:set(id, true); stage:solid(id, false); stage:solid("plug" .. i, true)
				e.f.hp, e.f.state, e.f.t, e.f.move = 0, "dead", 0, nil -- the stone lands on it
			end
		end
	end
end
local DUNES = { { x = 0, z = -30 }, { x = 24, z = 0 }, { x = -24, z = 0 } }
local queen = {
	id = "Earth7", temple = "Earth", index = 7, kind = "midboss", name = "story.Earth7.name", map = "Earth/Nest", sky = "evening", goal = {}, lines = {},
	ground = function(): string return "Sand" end,
	start = { { x = 0, z = 44 }, { x = 5, z = 44 } }, reward = reward(600, "BurrowTrail"), solids = nest, devices = stones,
	steps = {
		{ objective = "story.Earth7.1", say = { "story.Earth7.a", "story.Earth7.b" }, spawns = DUNES, waves = { { { kind = "Burrower", count = 2 } }, { { kind = "Burrower", count = 2 }, { kind = "Thrower", count = 1 } } } },
		{ objective = "story.Earth7.3", say = { "story.Earth7.e" }, hint = "story.Earth7.hint4", checkpoint = true, at = { { x = 0, z = 30 }, { x = 5, z = 30 } }, all = STONES, spawns = DUNES, stream = { of = { { kind = "Burrower" } }, alive = 2, every = 5, first = 2 }, each = topple,
			start = function(stage: any) for i, id in STONES do stage:solid(id, true); stage:solid("plug" .. i, false) end end,
			solve = function(stage: any, me: any): any
				for _, id in STONES do local d = stage.byId[id]; if not d.on then return { x = d.x + 4.5, z = d.z + 1.5, act = "stand", now = true } end end
				return nil
			end, done = function(stage: any) for i, id in STONES do stage:solid(id, false); stage:solid("plug" .. i, false) end end, after = { "story.Earth7.c" } },
		{ objective = "story.Earth7.2", at = { { x = 0, z = 30 }, { x = 5, z = 30 } }, boss = Bosses.Queen, start = Bosses.nest, after = { "story.Earth7.d" } },
	},
}

---------------------------------------------------------------- 8. The Colossus's Arm
local function goal(p: any, r: number): any return { x = p.x, y = p.y, z = p.z, r = r } end
local up = Parts.path(0, 20, 150, 26, 22, "rock")
-- The open hand: five fingers that curl and stretch.
up:go(0, 1, -20, 7, 12, { move = { y = 3, time = 5 } }):go(8, 1, -14, 6, 12, { move = { y = 4, time = 4.6, at = 0.3 } }):go(-9, 1, -14, 6, 12, { move = { y = 4, time = 5.4, at = 0.6 } })
up:go(-8, 1, -14, 6, 12, { move = { x = 6, time = 5 } }):go(9, 2, -13, 7, 10, { move = { y = 3, time = 4.4, at = 0.5 } }):go(4, 3, -15, 20, 12, { spot = true })
-- The wrist: plates that break under a foot.
for i = 1, 11 do up:go(if i % 4 < 2 then 5 else -5, 1.5, if i == 1 then -14 else -11.5, 8, 8, { crumble = 0.9, look = "slate" }) end
up:go(0, 1, -12, 18, 12, { spot = true })
local handRoute, handSpots = up:cut()
local handEnd = handRoute[#handRoute]
-- The forearm: a long slope that tilts from side to side while rock rolls down.
for i = 1, 24 do up:go(math.sin(i * 0.9) * 3, 2, -13, 16, if i % 4 == 0 then 13 else 9.5, { spot = i % 4 == 0 }) end
local armRoute, armSpots = up:cut()
local armEnd = armRoute[#armRoute]
-- The elbow: ledges swing as the arm bends.
for i = 1, 16 do up:go(if i % 2 == 0 then 6 else -4, 2.5, if i % 4 == 1 then -13.5 else -11.5, 9, 9, { move = if i % 3 == 0 then { y = 5, time = 4 + i % 2 } else { x = if i % 2 == 0 then -8 else 8, time = 4.5 + i % 3 * 0.6, at = i % 4 / 4 }, spot = false }); if i % 4 == 0 then up:go(0, 2, -13, 13, 10, { spot = true }) end end
-- The crook of the arm: room to fight, and it never lies still.
up:go(0, 1, -24, 46, 34, { spot = true })
local bend = { x = up.x, y = up.y, z = up.z }
local elbowRoute, elbowSpots = up:cut()
local elbowEnd = elbowRoute[#elbowRoute]
-- The upper arm: its stone skin comes off behind you.
for i = 1, 48 do
	local gap = i % 3 == 0
	up:go(math.sin(i * 0.55) * 6, if i % 4 == 0 then 3 else 1, if gap then -15 elseif i == 1 then -26 else -12, if i % 5 == 0 then 8 else 10, if gap then 8 else 9, { spot = i % 6 == 0, crumble = if i % 6 == 0 then nil else 2.2, look = if i % 2 == 0 then "slate" else "rock" })
end
-- The shoulder: a wide place, and Hushed on it.
up:go(0, 1, -30, 54, 44, { spot = true })
local skinRoute, skinSpots = up:cut()
local shoulder = { x = up.x, y = up.y, z = up.z }
-- A stone collar round it, open where you come up and where the neck begins.
for _, c in { { -26, 0, 2, 44 }, { 26, 0, 2, 44 }, { -17, 21, 18, 2 }, { 17, 21, 18, 2 }, { -17, -21, 18, 2 }, { 17, -21, 18, 2 } } do
	table.insert(up.solids, { x = shoulder.x + c[1], y = shoulder.y + 3.4, z = shoulder.z + c[2], w = c[3], d = c[4], h = 4, look = "stone" })
end
-- The chain round its neck: links that swing.
up:go(0, 2, -29, 10, 8)
for i = 1, 24 do up:go(if i % 4 < 2 then 5 else -5, 1.4, -12, if i % 6 == 0 then 12 else 8, if i % 6 == 0 then 10 else 8, { spot = i % 6 == 0, look = if i % 6 == 0 then "stone" else "gold", move = if i % 3 == 1 then { x = if i % 2 == 0 then 6 else -6, time = 4.4 } elseif i % 6 == 5 then { y = 4, time = 4 } else nil }) end
up:go(0, 1, -17, 22, 18, { spot = true })
local chainRoute, chainSpots = up:cut()
local chainEnd = chainRoute[#chainRoute]
-- The neck: straight up in turns.
up:go(0, 5, -17, 10, 8)
for i = 1, 36 do
	local a = i * 0.72
	local opts: any = { spot = i % 6 == 0 }
	if i % 6 == 3 then opts.move = { y = 4, time = 4.2 } elseif i % 6 == 4 or i % 6 == 1 then opts.crumble = 1.1; opts.look = "slate" end
	up:go(math.cos(a) * 13, 3.8, -math.sin(a) * 13 - 1, if i % 6 == 0 then 10 else 8, if i % 6 == 0 then 10 else 8, opts)
end
up:go(0, 3, -15, 24, 16, { spot = true })
local neckRoute, neckSpots = up:cut()
local neckEnd = neckRoute[#neckRoute]
local function here(p: any): { any } return { { x = p.x, y = p.y, z = p.z }, { x = p.x + 4, y = p.y, z = p.z } } end
local function run(objective: string, from: any, route: any, spots: any, more: any): any
	local s: any = { objective = objective, hint = "story.Earth8.hint", checkpoint = true, at = here(from), route = route, spots = spots, reach = goal(route[#route], 6), start = function(stage: any) Parts.wire(stage); Parts.arrive(stage, here(from)) end }
	for k, v in more do s[k] = v end
	return s
end
local SPLINTERS = { "splinter1", "splinter2", "splinter3" }
local splinters: { any } = {}
for i, p in { { -18, 4 }, { 18, 4 }, { 0, -15 } } do
	local x, z = shoulder.x + p[1], shoulder.z + p[2]
	table.insert(up.solids, { id = SPLINTERS[i], off = true, x = x, y = shoulder.y + 13, z = z, w = 3.4, d = 3.4, h = 13, turn = 30 * i, look = "hush" })
	table.insert(splinters, { id = SPLINTERS[i], kind = "none", x = x, y = shoulder.y, z = z, radius = 2.6 })
end
local FLINCH: any = { id = "Tremor", aim = function() return { { x = shoulder.x, z = shoulder.z } } end, hit = { kind = "ring", range = 40, width = 2, inner = 3 }, active = 1.5, delay = 1.2, opening = 0, damage = 8, jump = true, guard = "no", element = "Earth", knock = { push = 24, lift = 16, stun = 0.4 } }
local SCREE = { x = shoulder.x, y = shoulder.y, z = shoulder.z }
local arm = {
	id = "Earth8", temple = "Earth", index = 8, kind = "run", name = "story.Earth8.name", map = "Earth/Arm", sky = "high", bottom = 8, reach = 2100, goal = {}, lines = {},
	start = { { x = 0, y = 20, z = 154 }, { x = 5, y = 20, z = 154 } }, reward = reward(300), solids = up.solids, devices = splinters,
	steps = {
		run("story.Earth8.1", { x = 0, y = 20, z = 154 }, handRoute, handSpots, { say = { "story.Earth8.a", "story.Earth8.b" } }),
		run("story.Earth8.2", handEnd, armRoute, armSpots, { say = { "story.Earth8.c" }, hazards = phase(1.6, { Parts.rock({ hit = { kind = "circle", range = 0, radius = 5 }, count = 2, gap = 1 }) }),
			-- It turns in its sleep: every 9 seconds the slope tips to one side for 3.
			wind = function(t: number): (number, number)
				local n = t % 9
				if n < 6 then return 0, 0 end
				return (if math.floor(t / 9) % 2 == 0 then 1 else -1) * 11 * math.sin((n - 6) / 3 * math.pi), 0
			end }),
		run("story.Earth8.3", armEnd, elbowRoute, elbowSpots, { say = { "story.Earth8.d" }, reach = goal(bend, 12) }),
		{ objective = "story.Earth8.7", say = { "story.Earth8.j" }, checkpoint = true, at = here({ x = bend.x, y = bend.y, z = bend.z + 10 }), start = function(stage: any) Parts.arrive(stage, here({ x = bend.x, y = bend.y, z = bend.z + 10 })) end,
			spawns = { { x = bend.x - 14, y = bend.y, z = bend.z - 8 }, { x = bend.x + 14, y = bend.y, z = bend.z - 8 } }, each = function(stage: any) Parts.fence(stage, bend.x, bend.z, 48, 36) end,
			-- The arm tips one way, then the other. Everybody slides, they as well.
			wind = function(t: number): (number, number)
				local n = t % 7
				return if n < 4 then 0 else (if math.floor(t / 7) % 2 == 0 then 1 else -1) * 13 * math.sin((n - 4) / 3 * math.pi), 0
			end,
			waves = { { { kind = "Brawler", count = 2 } }, { { kind = "Thrower", count = 1 }, { kind = "Dancer", count = 1 }, { kind = "Brawler", count = 1 } } } },
		run("story.Earth8.4", { x = bend.x, y = bend.y, z = bend.z - 8 }, skinRoute, skinSpots, { say = { "story.Earth8.e" }, reach = goal(shoulder, 20), chase = { speed = 11, lead = 26, damage = 12 } }),
		{ objective = "story.Earth8.5", say = { "story.Earth8.f" }, checkpoint = true, at = here({ x = SCREE.x, y = SCREE.y, z = SCREE.z + 14 }), start = function(stage: any) Parts.arrive(stage, here({ x = SCREE.x, y = SCREE.y, z = SCREE.z + 14 })) end,
			spawns = { { x = SCREE.x - 18, y = SCREE.y, z = SCREE.z - 14 }, { x = SCREE.x + 18, y = SCREE.y, z = SCREE.z - 14 }, { x = SCREE.x, y = SCREE.y, z = SCREE.z - 16 } }, each = function(stage: any) Parts.fence(stage, SCREE.x, SCREE.z, 56, 46) end, waves = { { { kind = "Warden", count = 1 }, { kind = "Thrower", count = 2 } }, { { kind = "Dancer", count = 2 }, { kind = "Brawler", count = 1 } } } },
		-- Grey splinters in its shoulder keep it from waking gently. Every blow makes it flinch.
		{ objective = "story.Earth8.8", say = { "story.Earth8.k" }, hint = "story.Earth8.hint2", checkpoint = true, at = here({ x = SCREE.x, y = SCREE.y, z = SCREE.z + 12 }), all = SPLINTERS, hazards = phase(4.2, { FLINCH }),
			start = function(stage: any) Parts.arrive(stage, here({ x = SCREE.x, y = SCREE.y, z = SCREE.z + 12 })); Parts.stand(stage, SPLINTERS) end, used = Parts.beat(SPLINTERS, 11, "story.Earth8.l"), solve = Parts.nearest(SPLINTERS), done = function(stage: any) for _, id in SPLINTERS do stage:solid(id, false) end end,
			spawns = { { x = SCREE.x - 20, y = SCREE.y, z = SCREE.z - 14 }, { x = SCREE.x + 20, y = SCREE.y, z = SCREE.z - 14 } }, stream = { of = { { kind = "Dancer" }, { kind = "Brawler" } }, alive = 1, every = 13, first = 8 }, each = function(stage: any) Parts.fence(stage, SCREE.x, SCREE.z, 56, 46) end },
		run("story.Earth8.9", { x = SCREE.x, y = SCREE.y, z = SCREE.z - 10 }, chainRoute, chainSpots, { say = { "story.Earth8.m" }, reach = goal(chainEnd, 8) }),
		run("story.Earth8.6", { x = chainEnd.x, y = chainEnd.y, z = chainEnd.z }, neckRoute, neckSpots, { say = { "story.Earth8.g" }, hazards = phase(6, { Parts.rock({ hit = { kind = "circle", range = 0, radius = 4 }, damage = 10, delay = 1.5 }) }), after = { "story.Earth8.h", "story.Earth8.i" }, reach = goal(neckEnd, 7) }),
	},
}

---------------------------------------------------------------- 9. The Colossus
local posts: { any } = {}
for i, p in Bosses.PILLARS do table.insert(posts, { id = "post" .. i, kind = "none", x = p[1], z = p[2], radius = 3.4, toggle = true }) end
local colossus = {
	id = "Earth9", temple = "Earth", index = 9, kind = "guardian", name = "story.Earth9.name", map = "Earth/Summit", sky = "high", goal = {}, lines = {},
	ground = function(x: number, z: number): string
		local d = math.sqrt((x - 15.5) ^ 2 + (z - 15.5) ^ 2)
		return if d > 12.5 or (d > 7 and d < 8.2) then "Stone" else "Sand"
	end,
	start = { { x = 0, z = 40 }, { x = 6, z = 40 } }, reward = reward(1500), solids = Bosses.body(), devices = posts,
	steps = {
		{ objective = "story.Earth9.1", say = { "story.Earth9.a", "story.Earth9.b" }, boss = Bosses.Colossus, spawns = { { x = 0, z = -18 } }, start = Parts.wire, each = Bosses.stride, used = Bosses.crack, solve = Bosses.climb, route = Bosses.route(),
			after = { { who = "guardian", key = "story.Earth9.c" }, { who = "guardian", key = "story.Earth9.d" }, "story.Earth9.e" } },
	},
}

return { rockfall, bridge, cart, keeper, mesa, hall, queen, arm, colossus } :: { any }
