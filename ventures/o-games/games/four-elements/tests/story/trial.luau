--!nocheck
-- One made-up chapter with everything a chapter can have, for run_place.luau: ledges that move and crumble,
-- rising ground, something that follows, updrafts, wind, every kind of device, both rides, two bosses at
-- once with every shape of attack. Not part of the game.
local Shared = "../../src/shared/"
local function attack(id, more)
	local a = { id = id, hit = { kind = "circle", range = 0, radius = 7 }, delay = 1, damage = 2, opening = 1, aim = "target" }
	for k, v in more do a[k] = v end
	return a
end
local function boss(id, attacks, health)
	return { id = id, name = "story.ash", element = "Fire", health = health, size = 2, floor = 60, phases = { { untilHealth = 0.5, hint = "story.ash", rest = 0.2, attacks = attacks }, { untilHealth = 0, hint = "story.ash", rest = 0.2, attacks = attacks, wind = function() return 2, 0 end, flood = { from = 0, slow = 0.3, wave = { low = 59, high = 61, every = 6 } } } } }
end
local FLOOR = 20 -- everything stands well above the fall
local ROUTE = { { x = 0, y = FLOOR, z = 0 }, { x = 0, y = FLOOR, z = -20 }, { x = 0, y = FLOOR, z = -34 }, { x = 0, y = FLOOR + 1, z = -46 }, { x = 0, y = FLOOR + 1, z = -64 } }
local TRACK = { { x = 0, y = FLOOR, z = -120 }, { x = 0, y = FLOOR - 6, z = -220 }, { x = 60, y = FLOOR - 4, z = -300 }, { x = 160, y = FLOOR, z = -300 } }
local KINDS = { "lever", "wheel", "plate", "brazier", "bell", "mirror", "post", "trough", "lantern", "scale", "chime", "crystal", "ball" }
local devices = {}
for i, k in KINDS do table.insert(devices, { id = k, kind = k, x = -36 + i * 6, z = -70, y = FLOOR + 1, by = if k == "plate" then "stand" else "strike" }) end
table.insert(devices, { id = "source", kind = "brazier", x = -20, z = -80, y = FLOOR + 1, on = true, gives = "flame", by = "none" })
table.insert(devices, { id = "kiln", kind = "none", x = 20, z = -90, y = FLOOR + 1, takes = "flame", opens = "door" })
devices[1].opens = "bridge"

return {
	id = "Trial", temple = "Fire", index = 9, kind = "run", name = "story.ash", map = "common/Plaza", sky = "cave", start = { { x = 0, y = FLOOR, z = 0 }, { x = 3, y = FLOOR, z = 0 } }, goal = {}, lines = {}, reward = { essence = 1, items = {} }, bottom = 6,
	solids = {
		{ x = 0, y = FLOOR, z = 0, w = 16, d = 16 },
		{ x = 0, y = FLOOR, z = -20, w = 12, d = 10, crumble = 1.5 },
		{ x = -4, y = FLOOR, z = -34, w = 14, d = 10, move = { x = 8, time = 6 } },
		{ x = 0, y = FLOOR + 1, z = -74, w = 90, d = 56, look = "wood" },
		{ x = 0, y = FLOOR + 9, z = -98, w = 20, d = 2, h = 8, id = "door" },
		{ x = 40, y = FLOOR + 1, z = -110, w = 6, d = 14, id = "bridge", off = true },
		{ x = 20, y = FLOOR + 2, z = -60, w = 8, d = 8, water = 0.3 },
		{ x = -40, y = FLOOR + 26, z = -74, w = 10, d = 20 },
		{ x = 0, y = 60, z = 0, w = 100, d = 100, look = "marble" }, -- high above the start
	},
	devices = devices,
	steps = {
		{ objective = "story.Ash1.1", say = { "story.Ash1.a", { who = "guardian", key = "story.Ash1.b" } }, route = ROUTE, spots = { ROUTE[1], ROUTE[4] }, reach = { x = 0, y = FLOOR + 1, z = -64, r = 6 }, flood = { from = 0, rate = 0.3, to = 12 }, chase = { speed = 2, lead = 20 } },
		{ objective = "story.Ash1.2", checkpoint = true, at = { { x = 0, y = FLOOR + 1, z = -64 } }, all = { "lever", "wheel", "bell", "lantern", "kiln" },
			solve = function(stage, me)
				for _, id in { "lever", "wheel", "bell", "lantern" } do if not stage:on(id) then local d = stage.byId[id]; return { x = d.x, z = d.z, act = "strike" } end end
				if stage.carry[me.id] ~= "flame" then return { x = -20, z = -80, act = "stand" } end
				return { x = 20, z = -90, act = "stand" }
			end,
			each = function(stage)
				stage.data.n = (stage.data.n or 0) + 1
				if stage.data.n == 60 then stage:move("ball", 30, -84); stage:set("scale", true, 14); stage:set("mirror", true, 45); stage:thing("bird", { body = "Hawk", x = 0, y = FLOOR + 20, z = -70, fx = 1, fz = 0 }) end
				if stage.data.n == 200 then stage:thing("bird", nil) end
				-- A flame in reach is taken.
				for _, f in stage.players do if (f.x + 20) ^ 2 + (f.z + 80) ^ 2 < 16 and not stage.carry[f.id] then stage:give(f, "flame") end end
			end },
		{ objective = "story.Ash1.1", checkpoint = true, at = { { x = -30, y = FLOOR + 1, z = -74 } }, lifts = { { x = -40, z = -90, r = 5, from = FLOOR, to = FLOOR + 34, speed = 26 } }, wind = function(_, x, z) return if x < -33 then 0 else 1, 0 end,
			hold = { x = -30, z = -74, r = 6, time = 4 } },
		{ objective = "story.Ash1.2", checkpoint = true, at = { { x = 0, y = FLOOR, z = -120 } }, route = TRACK, ride = { speed = 30, half = 6, look = "Cart", obstacles = { { s = 60, kind = "beam" }, { s = 100, kind = "gap" }, { s = 140, kind = "rock", from = -6, to = 0 } } }, boarders = { { kind = "Brawler", s = 160, side = 2 } } },
		{ checkpoint = true, at = { { x = 0, y = FLOOR, z = -120 } }, route = TRACK, ride = { speed = 40, half = 14, up = 10, look = "Glider", obstacles = { { s = 60, kind = "ring", from = 6, y = 4, radius = 6 }, { s = 120, kind = "hawk", from = -4, to = 6 } } } },
		{ objective = "story.Ash1.2", at = { { x = 0, y = 60, z = 10 } }, bend = 0.5, spawns = { { x = -10, z = -10 }, { x = 10, z = -10 } }, bosses = {
			boss("Hawk", { attack("A", {}), attack("B", { hit = { kind = "lane", range = 30, width = 4 }, aim = "boss" }), attack("C", { hit = { kind = "cone", range = 16, angle = 50 }, aim = "boss", guard = "perfect" }), attack("D", { hit = { kind = "ring", range = 30, width = 2 }, aim = "boss", active = 1, jump = true }) }, 160),
			boss("Nobody", { attack("E", { hit = { kind = "sweep", range = 24, width = 2, turn = 180 }, aim = "boss", active = 1.4, jump = true, guard = "no" }), attack("F", { follow = 0.3, leave = { time = 4, dps = 1 } }), attack("G", { hit = { kind = "all", range = 60, safe = { { x = 0, z = 20, radius = 8 } } }, delay = 2, aim = "centre", everyone = true, guard = "no" }) }, 160),
		} },
		{ time = 1, start = function(stage) stage:say("colour", { element = "Fire", n = 1 }); stage:say("hint", { key = "story.Ash1.a" }) end },
	},
}
