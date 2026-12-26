--!strict
-- The nine chapters of the Water temple, in order. Owner: that temple's agent (stream 9). Source: plan/story.md.
-- Places made of many solids are in WaterParts.luau, the three bosses in WaterBosses.luau.
local Stage = require("../../story/Stage")
local Skills = require("../Skills")
local Bosses = require("./WaterBosses")
local Parts = require("./WaterParts")
local Course = require("../../story/Course")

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
local RAFT = { wheelA = "raftE", wheelB = "raftW" }
local function fountain(stage: any)
	for id, raft in RAFT do stage:solid(raft, stage:on(id)); stage:solid(raft .. "Low", not stage:on(id)) end
end
local function basins(stage: any, dt: number)
	fountain(stage)
	if not Parts.tick(stage, dt, 1) then return end
	Parts.soak(stage, function(x, z)
		for id, r in FULL do if stage:on(id) and Parts.within(r, x, z) then return true end end
		return false
	end)
end
-- For the test player: on the floor, walk round to where the climb begins.
local function toRaft(me: any, side: number): any
	local x = me.x * side
	if me.y > 3 and x < -12 then return { x = -22 * side, z = 46, act = "strike" } end
	if me.y < 3 and math.abs(me.x) > 36 and me.z < 27 then return { x = if me.x > 0 then 33 else -33, z = me.z, act = "strike" } end
	if me.y < 3 and not (x > 12.5 and x < 26 and me.z > 27 and me.z < 45) then return { x = 14 * side, z = 38, act = "strike" } end
	return nil
end
-- For the test player: off the gallery, to where the enemies are.
local function down(_: any, me: any): any
	if me.y < 5 then return nil end
	if math.abs(me.x) < 26 then return { x = me.x, z = -34, act = "stand", now = true } end
	return { x = if me.x > 0 then 38 else -38, z = me.z, act = "stand", now = true }
end
local FOUNTAIN: { any } = {
	{ id = "poolE", x = 37, y = 5, z = 14, w = 38, d = 60, h = 5, water = 0.4, off = true, look = "water" },
	{ id = "poolW", x = -37, y = 5, z = 14, w = 38, d = 60, h = 5, water = 0.4, off = true, look = "water" },
	{ id = "poolM", x = 0, y = 1.8, z = 0, w = 36, d = 68, h = 1.8, water = 0.4, off = true, look = "water" },
	{ x = 0, y = 1.2, z = 0, w = 24, d = 24, look = "marble" }, { x = 0, y = 1.2, z = 0, w = 24, d = 24, turn = 45, look = "marble" }, { x = 0, y = 2.4, z = 0, w = 17, d = 17, look = "marble" }, { x = 0, y = 2.4, z = 0, w = 17, d = 17, turn = 45, look = "marble" },
	-- Rafts lie on the dry floor, and float when their basin is full; from there a ledge leads up.
	{ id = "raftE", x = 28, y = 6, z = 30, w = 10, d = 10, h = 4.5, off = true, look = "wood", turn = 8 }, { id = "raftELow", x = 28, y = 1.1, z = 30, w = 10, d = 10, h = 1.1, look = "wood", turn = 8 },
	{ id = "raftW", x = -28, y = 6, z = 30, w = 10, d = 10, h = 4.5, off = true, look = "wood", turn = -8 }, { id = "raftWLow", x = -28, y = 1.1, z = 30, w = 10, d = 10, h = 1.1, look = "wood", turn = -8 },
	{ x = 39, y = 10, z = 21, w = 9, d = 8, h = 2, look = "stone" }, { x = -39, y = 10, z = 21, w = 9, d = 8, h = 2, look = "stone" },
	-- The east gallery, broken in two places
	{ x = 50, y = 14, z = 11, w = 12, d = 14, h = 14, look = "stone" }, { x = 50, y = 14, z = -8, w = 11, d = 10, h = 2, look = "stone" }, { x = 50, y = 14, z = -30, w = 12, d = 20, h = 14, look = "stone" },
	-- The aqueduct: up the west side, then along the north wall to the fountain's head
	{ x = -50, y = 14, z = 11, w = 12, d = 14, h = 14, look = "stone" }, { x = -50, y = 15.5, z = -6, w = 9, d = 8, h = 2, look = "stone" }, { x = -50, y = 17, z = -20, w = 9, d = 8, h = 2, crumble = 1, look = "tile" },
	{ x = -48, y = 18, z = -37, w = 13, d = 14, h = 18, look = "stone" }, { x = -31, y = 18.5, z = -44, w = 8, d = 9, h = 2, crumble = 1, look = "tile" }, { x = -20, y = 19, z = -44, w = 7, d = 9, h = 2, move = { y = 3, time = 5 }, look = "wood" },
	{ x = 0, y = 20, z = -45, w = 24, d = 14, h = 20, look = "marble" },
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
	step.at = { { x = -17, y = w.shaft.y, z = w.shaft.z + 17 } }
	step.reach = { x = 0, y = w.hall.y, z = w.hall.z, r = 14 }
	step.flood = { from = w.shaft.y - 16, rate = RISING[k], to = w.hall.y - 3, damage = 14 }
	for key, v in more do step[key] = v end
	return step
end
local function landing(k: number, waves: any, more: any): any
	local h = ways[k].hall
	-- An enemy thrown down the shaft climbs back into the hall, or the fight would never end.
	local function back(stage: any, dt: number)
		for _, e in stage.foes do
			local f = e.f
			e.lost = if f.state ~= "dead" and f.y < h.y - 6 then (e.lost or 0) + dt else 0
			if e.lost > 1.5 then e.lost = 0; stage.world.place(f.id, f.x * 0.5, h.y, h.z + 14) end
		end
	end
	local step: any = {
		each = back,
		spots = ways[k].spots, objective = "story.Water3.hall", waves = waves, checkpoint = true, at = { { x = h.x, y = h.y, z = h.z + 12 }, { x = h.x + 6, y = h.y, z = h.z + 12 } },
		spawns = { { x = -16, z = h.z - 8 }, { x = 16, z = h.z - 8 }, { x = 0, z = h.z - 15 }, { x = 16, z = h.z + 8 } }, flood = { from = h.y - 4, rate = 0 },
	}
	for key, v in more do step[key] = v end
	return step
end

---------------------------------------------------------------- 4 The Crab King
local function pillars(): { any }
	local out: { any } = {}
	for _, p in Bosses.POSTS do table.insert(out, { x = p.x, y = 13, z = p.z, w = 5, d = 5, h = 13, look = "stone" }) end
	return out
end
-- The test player learns the trick after a while: stand so that a post is between you and him.
local function bait(stage: any, me: any): any
	local b = stage.boss
	if not b or b.data.flipped or (stage.since < 25 and stage.losses == 0) then return nil end
	local best, near = nil, math.huge
	for _, p in Bosses.POSTS do
		local dx, dz = p.x - b.f.x, p.z - b.f.z
		local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
		local x, z = p.x + dx / d * 8, p.z + dz / d * 8
		local far = (x - me.x) ^ 2 + (z - me.z) ^ 2
		if d > 12 and math.abs(x) < 50 and math.abs(z) < 50 and far < near then best, near = { x = x, z = z, act = "stand", now = true }, far end
	end
	return best
end

---------------------------------------------------------------- 5 The Drowned Library
-- The koi swims along its way while a player is near and no Hushed is.
local SWIM, SCARED, ALONE = 7, 17, 24
local DOORS = { { x = 30, z = 0 }, { x = 0, z = -30 }, { x = -30, z = 0 } } -- from each room to the next
local function roomOf(x: number, z: number): number return if x > 0 then (if z > 0 then 1 else 2) elseif z < 0 then 3 else 4 end
-- For the test player: to somewhere in `room`, through the doors if need be.
local function toRoom(me: any, room: number, x: number, z: number): any
	local here = roomOf(me.x, me.z)
	if here == room then return { x = x, z = z, act = "stand" } end
	local d = DOORS[if here < room then here else here - 1]
	local on = if d.z == 0 then { x = d.x, z = if me.z > 0 then -4 else 4 } else { x = if me.x > 0 then -4 else 4, z = d.z }
	local lined = if d.z == 0 then math.abs(me.x - d.x) < 3 else math.abs(me.z - d.z) < 3
	local before = if d.z == 0 then { x = d.x, z = if me.z > 0 then 7 else -7 } else { x = if me.x > 0 then 7 else -7, z = d.z }
	local to = if lined then on else before
	return { x = to.x, z = to.z, act = "stand", now = true }
end
local ENTRY = {}
for _, r in Parts.ROOMS do table.insert(ENTRY, { x = r.at[1].x, y = 0, z = r.at[1].z, r = 9 }) end
local function guide(room: number): any
	local r = Parts.ROOMS[room]
	local way: { any } = {}
	for _, p in r.way do table.insert(way, { x = p.x, y = 0, z = p.z }) end
	local long = Course.length(way)
	local function show(stage: any)
		local p, fx, fz = Course.point(way, stage.data.koi)
		stage:thing("koi", { body = "Koi", x = p.x, y = 4, z = p.z, fx = fx, fz = fz, pose = if stage.data.scared then "scared" else "swim" })
	end
	local spawns = {}
	for _, w in r.wait do table.insert(spawns, { x = w.x, z = w.z }) end
	return {
		checkpoint = true, at = r.at, hint = "story.Water5.hint", spawns = spawns,
		start = function(stage)
			stage.data.koi, stage.data.met, stage.data.scared = 0, 0, false
			for i = 1, 3 do stage:solid("door" .. i, i >= room) end
			show(stage)
		end,
		each = function(stage, dt)
			local d = stage.data
			if room == 3 and Parts.tick(stage, dt, 2) then Parts.soak(stage, function(x, z) return x < -4 and z < -4 and x > -56 and z > -56 end) end
			local p = Course.point(way, d.koi)
			local scared, friend = false, false
			for _, e in stage.foes do if e.f.state ~= "dead" and (e.f.x - p.x) ^ 2 + (e.f.z - p.z) ^ 2 < SCARED ^ 2 then scared = true end end
			for _, f in stage:living() do if (f.x - p.x) ^ 2 + (f.z - p.z) ^ 2 < ALONE ^ 2 then friend = true end end
			d.scared = scared
			if not scared and friend then d.koi = math.min(long, d.koi + SWIM * dt) end
			local next = r.wait[d.met + 1]
			if next and d.koi >= next.s * long then
				d.met += 1
				for i, kind in next.foes do stage:spawnFoe({ kind = kind }, { x = next.x + (i - 1) * 4 - 4, z = next.z }) end
			end
			if Parts.tick(stage, dt, 0.2) then show(stage) end
		end,
		solved = function(stage) return stage.data.koi >= long - 0.1 and stage:enemies() == 0 end,
		spots = { ENTRY[room] },
		solve = function(stage, me)
			local foe, near = nil, math.huge
			for _, e in stage.foes do
				local d = (e.f.x - me.x) ^ 2 + (e.f.z - me.z) ^ 2
				if e.f.state ~= "dead" and d < near then foe, near = e.f, d end
			end
			if foe then return if roomOf(foe.x, foe.z) ~= roomOf(me.x, me.z) then toRoom(me, roomOf(foe.x, foe.z), foe.x, foe.z) else nil end
			local p = Course.point(way, math.min(long, stage.data.koi))
			return toRoom(me, roomOf(p.x, p.z), p.x, p.z)
		end,
	}
end
local function room(n: number, more: any): any
	local step = guide(n)
	step.objective = "story.Water5." .. n
	for k, v in more do step[k] = v end
	return step
end

---------------------------------------------------------------- 6 The Mirror Pools
-- Bells and mirrors can be struck again and again; what counts is which ice is there.
local function cold(stage: any, d: any)
	local c = Parts.COLD[d.id]
	if not c then return end
	for _, id in c.freeze or {} do stage:solid(id, true) end
	for _, id in c.thaw or {} do stage:solid(id, false) end
	stage:set(d.id, false)
end
-- Whoever steps off the ice climbs out where they were last safe.
local function swim(stage: any, dt: number)
	for _, f in stage:living() do
		if f.grounded and f.y < 0.3 and Parts.deep(f.x, f.z) then stage:slip(f, if stage.step.waves then 2 else 6) end
	end
	-- So do enemies, except the eels, who live there.
	for _, e in stage.foes do
		local f = e.f
		e.wet = if e.kind ~= "Eel" and f.state ~= "dead" and f.y < 0.3 and Parts.deep(f.x, f.z) then (e.wet or 0) + dt else 0
		local list = stage.step.at
		if e.wet > 0.8 and list then e.wet = 0; stage.world.place(f.id, if f.x > 0 then 14 else -14, 0, list[1].z) end
	end
	if Parts.tick(stage, dt, 1) then stage.nature.stage = stage end
end
-- Eels under the ice: a ripple, then the sheet over it is gone.
local function eels(tiles: { string }, rest: number): any
	return { untilHealth = 0, rest = rest, attacks = { {
		id = "Shatter", hit = { kind = "circle", range = 0, radius = 5.5 }, delay = 1.6, opening = 0, damage = 10, element = "Water",
		when = function(b)
			local s = b.stage
			if not s then return false end
			local there = {}
			for _, id in tiles do if s.course.on[id] then table.insert(there, id) end end
			b.data.tile = there[math.floor(b.rng() * #there) + 1]
			return b.data.tile ~= nil
		end,
		aim = function(b) local t = Parts.TILES[b.data.tile]; return { { x = t[1], z = t[2] } } end,
		on = { land = function(b) b.stage:solid(b.data.tile, false) end },
	} } }
end
-- For the test player: the first thing on the list that is still to do. { "strike", device, ids that must
-- be there, ids that must be gone } or { "go", x, z }.
local function crossing(plan: { any }): any
	return function(stage, me)
		local on = stage.course.on
		for _, p in plan do
			if me.z < p.beyond then continue end -- already past this bank
			for _, s in p.strikes do
				local good = true
				for _, id in s.ice or {} do if not on[id] then good = false end end
				for _, id in s.gone or {} do if on[id] then good = false end end
				if not good then local d = stage.byId[s[1]]; return { x = d.x, z = d.z, act = "strike" } end
			end
			if math.abs(me.x) > 2.5 and me.z > p.edge then return { x = 0, z = p.edge + 1.5, act = "stand" } end
			return { x = 0, z = p.to, act = "stand" }
		end
		return nil
	end
end
local BANKS = { { x = 0, y = 0, z = 44 }, { x = 0, y = 0, z = 14 }, { x = 0, y = 0, z = -21 }, { x = 0, y = 0, z = -36 }, { x = 0, y = 0, z = -53, r = 3.5 } } -- the last one only counts beyond its icefall

---------------------------------------------------------------- 7 The Bell Diver
local function bellTower(i: number): any
	local p = Bosses.BELLS[i]
	return { id = "bell" .. i, kind = "bell", x = p.x, z = p.z, radius = 2, time = Bosses.SILENT }
end
local function ringNext(stage: any, me: any): any
	local b = stage.boss
	if b and (b.mode == "open" and b.openK > 1) then return nil end
	local best, near = nil, math.huge
	for i in Bosses.BELLS do
		local d = stage.byId["bell" .. i]
		local far = (d.x - me.x) ^ 2 + (d.z - me.z) ^ 2
		if not d.on and far < near then best, near = { x = d.x, z = d.z, act = "strike", now = true }, far end
	end
	return best
end

---------------------------------------------------------------- 8 The Undersea Tunnel
local glass, hatches, runs = Parts.tunnel()
local SPEED = { 11, 11.5, 12, 12.5, 13, 13.5 } -- the crack behind you, studs a second
local LEAK: any = { untilHealth = 0, rest = 1.6, attacks = { { id = "Leak", aim = "target", hit = { kind = "circle", range = 0, radius = 3.6 }, delay = 1, opening = 0, damage = 9, element = "Water" } } }
local function stretch(k: number, more: any): any
	local r = runs[k]
	local step: any = Parts.breakable(r.hatches, Parts.HATCH)
	step.objective, step.hint, step.checkpoint = "story.Water8.1", "story.Water8.hint", true
	step.route, step.spots, step.chase = r.route, r.spots, { speed = SPEED[k], lead = 34, damage = 14 }
	local before = runs[k - 1].pocket
	step.at = { { x = before.x, y = before.y, z = before.z + 4 }, { x = before.x + 4, y = before.y, z = before.z + 4 } }
	step.reach = { x = r.pocket.x, y = r.pocket.y, z = r.pocket.z, r = 13 }
	for key, v in more do step[key] = v end
	return step
end
local function breath(k: number, waves: any, more: any): any
	local p = runs[k].pocket
	local step: any = { objective = "story.Water8.2", waves = waves, checkpoint = true, at = { { x = p.x, y = p.y, z = p.z + 8 }, { x = p.x + 4, y = p.y, z = p.z + 8 } }, spawns = { { x = p.x - 9, z = p.z - 9 }, { x = p.x + 9, z = p.z - 9 } } }
	for key, v in more do step[key] = v end
	return step
end

---------------------------------------------------------------- 9 The Leviathan
local function pools(): { any }
	local out: { any } = {}
	for i, p in Bosses.HIGH do table.insert(out, { id = "high" .. i, x = p.x, y = 3, z = p.z, w = 14, d = 14, h = 3, look = "stone" }) end
	return out
end
-- The test player waits on a platform while the tide is in, and otherwise goes for the head.
local function highGround(stage: any, me: any): any
	local b = stage.boss
	if not b or b.phase ~= 2 or b.mode == "open" or Stage.tide(Bosses.TIDE, 0, stage.t + 1.5) < 0.6 then return nil end
	local best, near = nil, math.huge
	for _, p in Bosses.HIGH do
		local d = (p.x - me.x) ^ 2 + (p.z - me.z) ^ 2
		if d < near then best, near = { x = p.x, z = p.z, act = if me.y < 2 then "jump" else "stand", now = true }, d end
	end
	return best
end

return {
	{
		id = "Water1", temple = "Water", index = 1, kind = "fight", name = "story.Water1.name", map = "Water/LowTide", sky = "day", start = START, goal = {}, lines = {},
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
		id = "Water2", temple = "Water", index = 2, kind = "puzzle", name = "story.Water2.name", map = "Water/DryFountain", sky = "day", start = { { x = 0, z = 44 }, { x = 6, z = 44 } }, goal = {}, lines = {},
		reward = { essence = 300, items = {} }, solids = FOUNTAIN, ground = function() return "Stone" end,
		devices = {
			{ id = "wheelA", kind = "wheel", x = 0, z = -30, opens = "poolE" },
			{ id = "wheelB", kind = "wheel", x = 51, y = 14, z = -36, opens = "poolW" },
			{ id = "wheelC", kind = "wheel", x = 0, y = 20, z = -47, opens = "poolM" },
		},
		steps = {
			{ objective = "story.Water2.1", say = { "story.Water2.a", "story.Water2.b" }, start = fountain, waves = { { { kind = "Brawler", count = 2 }, { kind = "Thrower", count = 1 } }, { { kind = "Warden", count = 1 }, { kind = "Crab", count = 1 } } } },
			{ objective = "story.Water2.2", say = { "story.Water2.c" }, all = { "wheelA" }, solve = function(stage) return Parts.next(stage, { "wheelA" }) end, each = basins, after = { "story.Water2.d" }, quiet = 2 },
			{
				objective = "story.Water2.3", hint = "story.Water2.hint1", checkpoint = true, at = { { x = 10, z = 40 }, { x = 4, z = 40 } }, all = { "wheelB" }, start = fountain, each = basins,
				route = { { x = 14, y = 0, z = 38 }, { x = 28, y = 6, z = 30 }, { x = 39, y = 10, z = 21 }, { x = 50, y = 14, z = 11 }, { x = 50, y = 14, z = -8 }, { x = 50, y = 14, z = -32 } },
				spots = { { x = 50, y = 14, z = 11 } }, stream = { of = { { kind = "Thrower" } }, alive = 1, every = 10, first = 6 }, spawns = { { x = 30, z = -30 }, { x = 8, z = 0 } },
				solve = function(stage, me) return if me.y > 11 and me.z < -21 then Parts.next(stage, { "wheelB" }) else toRaft(me, 1) end,
				after = { "story.Water2.e" }, quiet = 2,
			},
			{ objective = "story.Water2.4", checkpoint = true, at = { { x = 0, z = -30 }, { x = 6, z = -30 } }, start = fountain, each = basins, solve = down, spawns = { { x = 0, z = 40 }, { x = 12, z = -20 }, { x = -12, z = -20 } }, waves = { { { kind = "Eel", count = 2 }, { kind = "Dancer", count = 1 } }, { { kind = "Eel", count = 1 }, { kind = "Brawler", count = 2 } } } },
			{
				objective = "story.Water2.5", hint = "story.Water2.hint2", checkpoint = true, at = { { x = -10, z = 40 }, { x = -4, z = 40 } }, all = { "wheelC" }, start = fountain, each = basins,
				route = { { x = -14, y = 0, z = 38 }, { x = -28, y = 6, z = 30 }, { x = -39, y = 10, z = 21 }, { x = -50, y = 14, z = 11 }, { x = -50, y = 15.5, z = -6 }, { x = -50, y = 17, z = -20 }, { x = -48, y = 18, z = -38 }, { x = -31, y = 18.5, z = -44 }, { x = -20, y = 20, z = -44 }, { x = 0, y = 20, z = -45 } },
				spots = { { x = 50, y = 14, z = 11 }, { x = -50, y = 14, z = 11 }, { x = -48, y = 18, z = -38 } }, stream = { of = { { kind = "Thrower" } }, alive = 1, every = 10, first = 6 }, spawns = { { x = -28, z = -30 }, { x = -12, z = 0 } },
				solve = function(stage, me) return if me.y > 18 and me.x > -13 then Parts.next(stage, { "wheelC" }) else toRaft(me, -1) end,
				after = { "story.Water2.f" },
			},
			{ objective = "story.Water2.6", checkpoint = true, at = { { x = 0, z = 14 }, { x = 6, z = 14 } }, start = fountain, each = basins, solve = down, spawns = { { x = -14, z = 30 }, { x = 14, z = 30 }, { x = 0, z = -30 } }, waves = { { { kind = "Eel", count = 2 }, { kind = "Crab", count = 1 } }, { { kind = "Warden", count = 1 }, { kind = "Dancer", count = 1 }, { kind = "Eel", count = 1 } } }, after = { "story.Water2.g" } },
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
	{
		id = "Water4", temple = "Water", index = 4, kind = "midboss", name = "story.Water4.name", map = "Water/CrabCourt", sky = "day", start = START, goal = {}, lines = {},
		reward = { essence = 600, items = { "look:CrabWalk" } }, solids = pillars(), ground = function(x, z) return if math.sqrt((x - 15.5) ^ 2 + (z - 15.5) ^ 2) > 12.5 then "Stone" else "Sand" end,
		steps = {
			{ objective = "story.Water4.1", say = { "story.Water4.a" }, waves = { { { kind = "Crab", count = 2 } }, { { kind = "Crab", count = 1 }, { kind = "Thrower", count = 1 } } }, after = { "story.Water4.b" } },
			{ objective = "story.Water4.2", say = { "story.Water4.c" }, at = START, boss = Bosses.CrabKing, solve = bait, after = { "story.Water4.d", "story.Water4.e" } },
		},
	},
	{
		id = "Water5", temple = "Water", index = 5, kind = "fight", name = "story.Water5.name", map = "Water/DrownedLibrary", sky = "deep", start = Parts.ROOMS[1].at, goal = {}, lines = {},
		reward = { essence = 300, items = {} }, solids = Parts.library(), ground = function() return "Stone" end,
		steps = {
			room(1, { say = { "story.Water5.a", "story.Water5.b" }, after = { "story.Water5.c" } }),
			room(2, { say = { "story.Water5.d" } }),
			room(3, { say = { "story.Water5.e" } }),
			room(4, { say = { "story.Water5.f" }, after = { "story.Water5.g", "story.Water5.h" }, done = function(stage) stage:thing("koi", nil) end }),
		},
	},
	{
		id = "Water6", temple = "Water", index = 6, kind = "puzzle", name = "story.Water6.name", map = "Water/MirrorPools", sky = "cave", start = { { x = 0, z = 48 }, { x = 6, z = 48 } }, goal = {}, lines = {},
		reward = { essence = 300, items = {} }, solids = Parts.mirrors(),
		ground = function(x, z) return if Parts.deep((x - 15.5) * 4, (z - 15.5) * 4) then "Pool" else "Stone" end,
		devices = {
			{ id = "bell1", kind = "bell", x = -16, z = 42 },
			{ id = "bell2", kind = "bell", x = -24, z = 14 }, { id = "mirror1", kind = "mirror", x = 24, z = 14 }, { id = "bell3", kind = "bell", x = -10, z = 12 },
			{ id = "bell4", kind = "bell", x = -24, z = -20 }, { id = "mirror2", kind = "mirror", x = 4, z = -34 }, { id = "bell5", kind = "bell", x = -4, z = -34 },
		},
		steps = {
			{ objective = "story.Water6.1", hint = "story.Water6.hint1", say = { "story.Water6.a", "story.Water6.b" }, used = cold, each = swim, spots = BANKS, hazards = eels({ "a1", "a2" }, 5), reach = { x = 0, z = 14, r = 5 },
				solve = crossing({ { beyond = 19, edge = 37, to = 14, strikes = { { "bell1", ice = { "a1", "a2" } } } } }) },
			{ objective = "story.Water6.2", checkpoint = true, at = { { x = 0, z = 14 }, { x = 5, z = 14 } }, spots = BANKS, used = cold, each = swim, spawns = { { x = -40, z = 14 }, { x = 40, z = 14 } }, waves = { { { kind = "Eel", count = 2 } }, { { kind = "Eel", count = 1 }, { kind = "Brawler", count = 2 } } } },
			{ objective = "story.Water6.3", hint = "story.Water6.hint2", say = { "story.Water6.c" }, checkpoint = true, at = { { x = 0, z = 14 }, { x = 5, z = 14 } }, spots = BANKS, used = cold, each = swim, hazards = eels({ "b1", "b2", "b3" }, 7), reach = { x = 0, z = -21, r = 5 },
				solve = crossing({ { beyond = -12.5, edge = 9, to = -21, strikes = { { "bell2", ice = { "b1", "b3" } }, { "mirror1", gone = { "fall1" } }, { "bell3", ice = { "b2" } } } }, { beyond = -30, edge = -30, to = -21, strikes = {} } }) },
			{ objective = "story.Water6.2", checkpoint = true, at = { { x = 0, z = -21 }, { x = 5, z = -21 } }, spots = BANKS, used = cold, each = swim, spawns = { { x = -40, z = -20 }, { x = 40, z = -20 } }, waves = { { { kind = "Dancer", count = 1 }, { kind = "Eel", count = 1 } }, { { kind = "Eel", count = 1 }, { kind = "Thrower", count = 1 } } } },
			{ objective = "story.Water6.4", hint = "story.Water6.hint3", say = { "story.Water6.d" }, checkpoint = true, at = { { x = 0, z = -21 }, { x = 5, z = -21 } }, spots = BANKS, used = cold, each = swim, hazards = eels({ "c1", "c2" }, 6), reach = { x = 0, z = -53, r = 5 },
				solve = crossing({ { beyond = -31, edge = -27, to = -36, strikes = { { "bell4", ice = { "c1" } } } }, { beyond = -48, edge = -60, to = -53, strikes = { { "mirror2", gone = { "fall2" } }, { "bell5", ice = { "c2" } } } }, { beyond = -70, edge = -70, to = -53, strikes = {} } }),
				after = { "story.Water6.e" } },
		},
	},
	{
		id = "Water7", temple = "Water", index = 7, kind = "midboss", name = "story.Water7.name", map = "Water/BellWreck", sky = "deep", start = START, goal = {}, lines = {},
		reward = { essence = 600, items = { "look:BellToll" } }, ground = function(x, z) return if math.max(math.abs(x - 15.5), math.abs(z - 15.5)) > 11 then "Sand" else "Stone" end,
		devices = { bellTower(1), bellTower(2), bellTower(3), bellTower(4) },
		steps = {
			{ objective = "story.Water7.1", say = { "story.Water7.a" }, waves = { { { kind = "Dancer", count = 2 } }, { { kind = "Warden", count = 1 }, { kind = "Thrower", count = 2 } } } },
			{ objective = "story.Water7.2", say = { "story.Water7.b" }, checkpoint = true, all = { "bell1", "bell2", "bell3", "bell4" }, solve = ringNext, stream = { of = { { kind = "Brawler" } }, alive = 1, every = 12, first = 5 }, after = { "story.Water7.c" } },
			{ objective = "story.Water7.3", at = START, boss = Bosses.BellDiver, solve = ringNext, start = function(stage) for i in Bosses.BELLS do stage:set("bell" .. i, false) end end, after = { "story.Water7.d", "story.Water7.e" } },
		},
	},
	{
		id = "Water8", temple = "Water", index = 8, kind = "run", name = "story.Water8.name", map = "Water/UnderseaTunnel", sky = "deep", goal = {}, lines = {},
		start = { { x = 0, y = 60, z = -10 }, { x = 4, y = 60, z = -10 } }, reward = { essence = 300, items = {} }, solids = glass, devices = hatches, bottom = 40,
		steps = {
			stretch(1, { say = { "story.Water8.a", "story.Water8.b" } }),
			breath(1, { { { kind = "Dancer", count = 1 }, { kind = "Brawler", count = 1 } } }, {}),
			stretch(2, {}),
			breath(2, { { { kind = "Crab", count = 2 } } }, { after = { "story.Water8.c" } }),
			stretch(3, { hazards = LEAK }),
			breath(3, { { { kind = "Warden", count = 1 }, { kind = "Thrower", count = 1 } } }, {}),
			stretch(4, { hazards = LEAK, say = { "story.Water8.d" } }),
			breath(4, { { { kind = "Dancer", count = 2 } }, { { kind = "Crab", count = 1 } } }, {}),
			stretch(5, { hazards = LEAK }),
			breath(5, { { { kind = "Warden", count = 1 }, { kind = "Dancer", count = 1 } } }, { after = { "story.Water8.e" } }),
			stretch(6, { hazards = LEAK, after = { "story.Water8.f" } }),
		},
	},
	{
		id = "Water9", temple = "Water", index = 9, kind = "guardian", name = "story.Water9.name", map = "Water/LeviathanDeep", sky = "storm", start = { { x = 0, z = 14 }, { x = 6, z = 14 } }, goal = {}, lines = {},
		reward = { essence = 1500, items = {} }, solids = pools(),
		ground = function(x, z)
			for _, p in Bosses.POOLS do if ((x - 15.5) * 4 - p.x) ^ 2 + ((z - 15.5) * 4 - p.z) ^ 2 < p.r ^ 2 then return "Pool" end end
			return "Stone"
		end,
		steps = {
			{ objective = "story.Water9.1", say = { "story.Water9.a", "story.Water9.b" }, at = { { x = 10, z = 16 }, { x = -10, z = 16 } }, boss = Bosses.Leviathan, solve = highGround, after = { { who = "guardian", key = "story.Water9.c" }, { who = "guardian", key = "story.Water9.d" }, "story.Water9.e" } },
		},
	},
} :: { Stage.Chapter }
