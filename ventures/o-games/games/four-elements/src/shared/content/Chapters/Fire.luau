--!strict
-- The nine chapters of the Fire temple, in order. Owner: that temple's agent (stream 9). Source: plan/story.md.
local Stage = require("../../story/Stage")
local Skills = require("../Skills")
local Parts = require("./FireParts")
local near, nearest = Parts.near, Parts.nearest

local function stone(_: number, _: number): string return "Stone" end
local function circle(r: number): any return { kind = "circle", range = 0, radius = r } end
local function lane(range: number, width: number): any return { kind = "lane", range = range, width = width } end
local function rest(seconds: number, attacks: { any }): any return { untilHealth = 0, rest = seconds, attacks = attacks } end
-- Embers that fall on whoever is there, at the height they stand on.
local function overhead(b: any): { any }
	local out = {}
	for _, o in b:living() do table.insert(out, { x = o.x, z = o.z, y = o.y, prey = o.id }) end
	return out
end
local function embers(every: number, damage: number): any
	return rest(every, { { id = "Ember", aim = overhead, follow = 0.6, hit = circle(4), delay = 1.3, opening = 0, damage = damage, element = "Fire" } })
end
-- Spots around a landing where enemies climb up.
local function edges(s: any): { any }
	local w, d = s.w / 2 - 4, s.d / 2 - 4
	return { { x = s.x - w, y = s.y, z = s.z - d }, { x = s.x + w, y = s.y, z = s.z - d }, { x = s.x - w, y = s.y, z = s.z }, { x = s.x + w, y = s.y, z = s.z } }
end
-- Where players stand on a landing when an attempt starts there.
local function on(s: any): { any } return { { x = s.x, y = s.y, z = s.z + 8 }, { x = s.x + 6, y = s.y, z = s.z + 8 } } end
-- An enemy knocked off a landing is out of the fight, also when it comes down on another ledge.
local function ringOut(s: any): (any) -> ()
	return function(stage)
		for _, e in stage.foes do
			local f = e.f
			if f.state ~= "dead" and (f.y < s.y - 15 or f.grounded and (math.abs(f.x - s.x) > s.w / 2 + 2 or math.abs(f.z - s.z) > s.d / 2 + 2)) then f.hp, f.state = 0, "dead" end
		end
	end
end
-- What the test player does with a list of devices: strike the first that is off.
local function strikes(ids: { string }): (any, any) -> any
	return function(stage, me)
		local d = nearest(stage.devices, me, function(o) return table.find(ids, o.id) ~= nil and not o.on end)
		return if d then { x = d.x, z = d.z, act = "strike" } else { act = "fight" }
	end
end

---------------------------------------------------------------- 1 Ash Run
local function ashRun(): any
	local t = Parts.trail(0, 40, 40, "north")
	-- The grain terrace: broken paving over burning stubble.
	t:slab(26, 26, { look = "stone", safe = true })
	t:slab(12, 12, { gap = 6 }):slab(10, 10, { gap = 7, side = 5 }):slab(14, 10, { gap = 7, side = -9, up = 2 }):slab(9, 9, { gap = 8 })
	t:slab(16, 12, { gap = 7, side = 6, up = 2, look = "stone", safe = true })
	t:slab(9, 9, { gap = 8, up = 3 }):slab(24, 5, { gap = 6, side = -4, look = "dark" }):slab(9, 9, { gap = 8 }):slab(9, 9, { gap = 8, side = 6, up = 2 })
	t:slab(16, 12, { gap = 7, look = "stone", safe = true })
	-- Hay carts rolling across the lane.
	t:slab(9, 9, { gap = 8, side = -7, look = "wood", move = { x = 14, time = 6 } }):slab(9, 9, { gap = 8, side = 7, up = 1 }):slab(9, 9, { gap = 8, side = -8, look = "wood", move = { x = 16, time = 5.5 } })
	t:slab(16, 12, { gap = 8, side = 8, look = "stone", safe = true })
	t:slab(9, 9, { gap = 8, side = -6 }):slab(24, 5, { gap = 6, look = "dark", up = 2 }):slab(9, 9, { gap = 8, side = 5 }):slab(9, 9, { gap = 8, side = 6, look = "wood", move = { x = -12, time = 5 } })
	t:slab(48, 52, { gap = 7, up = 1, look = "stone", safe = true })
	local yard = t.last
	local r1, s1 = t:cut()
	-- The great barn, on fire: beams, half-burnt floors that give way, a hoist that goes up and down.
	t:turn("north")
	t:slab(12, 12, { gap = 6, up = 2, look = "wood" }):slab(30, 4, { gap = 6, look = "dark" }):slab(9, 9, { gap = 7, crumble = 1.2, look = "wood" }):slab(9, 9, { gap = 8, up = 2, crumble = 1.2, look = "wood" })
	t:slab(14, 14, { gap = 7, up = 1, look = "stone", safe = true })
	t:slab(9, 9, { gap = 7, look = "iron", move = { y = 12, time = 7 } })
	t:slab(14, 14, { gap = 7, up = 12, look = "wood", safe = true }):turn("west")
	t:slab(34, 4, { gap = 6, look = "dark" }):slab(9, 9, { gap = 7, up = 2, crumble = 1.1, look = "wood" }):slab(9, 9, { gap = 8, crumble = 1.1, look = "wood" }):slab(9, 9, { gap = 8, up = 2, crumble = 1.1, look = "wood" })
	t:slab(14, 14, { gap = 7, look = "stone", safe = true })
	t:slab(9, 9, { gap = 8, look = "iron", move = { z = 12, time = 6 } }):slab(9, 9, { gap = 8 }):slab(9, 9, { gap = 8, look = "iron", move = { z = -12, time = 5 } })
	t:slab(26, 26, { gap = 8, look = "stone", safe = true })
	local loft = t.last
	local rb, sb = t:cut()
	-- The vineyard terrace: a long walk crossed by fire vents, odd ones and even ones in turn.
	t:turn("north")
	t:slab(76, 15, { up = 1, look = "stone", rail = true })
	local walk1 = t.last
	t:slab(18, 18, { gap = 7, up = 2, safe = true }):turn("east")
	t:slab(76, 15, { gap = 6, look = "stone", rail = true })
	local walk2 = t.last
	t:slab(18, 18, { gap = 7, up = 2, safe = true }):turn("north")
	t:slab(66, 15, { gap = 6, look = "stone", rail = true })
	local walk3 = t.last
	t:slab(48, 48, { gap = 7, up = 1, look = "stone", safe = true })
	local court = t.last
	local r2, s2 = t:cut()
	local vents: { { any } } = { {}, {} }
	for _, w in { walk1, walk2, walk3 } do
		local along = w.w > w.d
		local n = 0
		for at = -(if along then w.w else w.d) / 2 + 12, (if along then w.w else w.d) / 2 - 8, 9 do
			n += 1
			table.insert(vents[n % 2 + 1], if along then { x = w.x + at, z = w.z - 7, fx = 0, fz = 1, y = w.y } else { x = w.x - 7, z = w.z + at, fx = 1, fz = 0, y = w.y })
		end
	end
	local function vent(id: string, list: { any }): any return { id = id, aim = function() return list end, hit = lane(14, 2.6), delay = 1.3, active = 0.9, opening = 0, damage = 16, element = "Fire" } end
	-- The temple stair: roofs that give way, carts swinging on chains.
	t:turn("north")
	t:slab(12, 12, { gap = 6, look = "stone" }):slab(9, 9, { gap = 7, up = 3, crumble = 0.9, look = "roof" }):slab(9, 9, { gap = 7, up = 3, crumble = 0.9, look = "roof" }):slab(9, 9, { gap = 7, up = 3, crumble = 0.9, look = "roof", side = 5 })
	t:slab(14, 14, { gap = 7, up = 2, look = "stone", safe = true })
	t:slab(9, 9, { gap = 8, side = -7, look = "dark", move = { x = 14, time = 6 } }):slab(9, 9, { gap = 8, side = 7, up = 2 }):slab(9, 9, { gap = 8, side = -7, up = 1, look = "dark", move = { x = 14, time = 5, at = 0.5 } })
	t:slab(14, 14, { gap = 8, side = 7, up = 2, look = "stone", safe = true })
	t:slab(9, 9, { gap = 7, up = 3, crumble = 0.8, look = "roof", side = 4 }):slab(9, 9, { gap = 7, up = 3, crumble = 0.8, look = "roof", side = -8 }):slab(9, 9, { gap = 7, up = 3, crumble = 0.8, look = "roof" }):slab(9, 9, { gap = 7, up = 3, crumble = 0.8, look = "roof", side = 4 })
	t:slab(14, 14, { gap = 7, up = 2, look = "stone", safe = true })
	t:slab(24, 5, { gap = 6, look = "dark" }):slab(9, 9, { gap = 8, look = "dark", move = { y = 8, time = 6 } }):slab(9, 9, { gap = 8, up = 6, crumble = 0.8, look = "roof", side = 5 }):slab(9, 9, { gap = 8, side = -7, look = "dark", move = { x = 12, time = 5 } }):slab(9, 9, { gap = 8, up = 3, crumble = 0.8, look = "roof" })
	t:slab(40, 36, { gap = 7, up = 2, look = "stone", safe = true })
	local door = t.last
	local r3, s3 = t:cut()
	return {
		scene = { vents = vents, court = court, door = door }, -- for the map
		solids = t.solids, start = { { x = 0, y = 40, z = 27 }, { x = 6, y = 40, z = 27 } }, bottom = 14,
		devices = {
			{ id = "winchL", kind = "wheel", x = court.x - 18, y = court.y, z = court.z + 10 }, { id = "winchR", kind = "wheel", x = court.x + 18, y = court.y, z = court.z - 10 },
			{ id = "bell", kind = "bell", x = door.x, y = door.y, z = door.z - 14 },
		},
		steps = {
			{ objective = "story.Fire1.1", say = { "story.Fire1.a", "story.Fire1.b" }, hint = "story.Fire1.h1", flood = { from = 28, rate = 0 }, route = r1, spots = s1, reach = { x = yard.x, y = yard.y, z = yard.z, r = 14 }, chase = { speed = 9, lead = 45, damage = 10 } },
			{ objective = "story.Fire1.2", say = { "story.Fire1.c" }, hint = "story.Fire1.h2", checkpoint = true, at = on(yard), spawns = edges(yard), each = ringOut(yard), waves = { { { kind = "Hound", count = 3 } }, { { kind = "Hound", count = 2 }, { kind = "Brawler", count = 2 } } } },
			{ objective = "story.Fire1.7", say = { "story.Fire1.j" }, hint = "story.Fire1.h7", checkpoint = true, at = on(yard), flood = { from = 40, rate = 0 }, route = rb, spots = sb, reach = { x = loft.x, y = loft.y, z = loft.z, r = 9 }, chase = { speed = 6, lead = 45, damage = 10 }, hazards = embers(4, 8) },
			{ objective = "story.Fire1.3", say = { "story.Fire1.d" }, hint = "story.Fire1.h3", checkpoint = true, at = on(loft), flood = { from = 60, rate = 0 }, route = r2, spots = s2, reach = { x = court.x, y = court.y, z = court.z, r = 14 }, chase = { speed = 6, lead = 50, damage = 10 },
				hazards = rest(0.6, { vent("VentOdd", vents[1]), vent("VentEven", vents[2]) }) },
			{ objective = "story.Fire1.4", say = { "story.Fire1.e" }, hint = "story.Fire1.h4", checkpoint = true, at = on(court), spawns = edges(court), each = ringOut(court), waves = { { { kind = "Thrower", count = 2 }, { kind = "Brawler", count = 1 } }, { { kind = "Warden", count = 1 }, { kind = "Thrower", count = 1 }, { kind = "Hound", count = 1 } } }, all = { "winchL", "winchR" }, solve = strikes({ "winchL", "winchR" }) },
			{ objective = "story.Fire1.5", say = { "story.Fire1.f" }, hint = "story.Fire1.h5", checkpoint = true, at = on(court), flood = { from = 64, rate = 0 }, route = r3, spots = s3, reach = { x = door.x, y = door.y, z = door.z, r = 12 }, chase = { speed = 6, lead = 45, damage = 10 }, hazards = embers(3.5, 8) },
			{ objective = "story.Fire1.6", hint = "story.Fire1.h2", checkpoint = true, at = on(door), all = { "bell" }, solve = strikes({ "bell" }), after = { "story.Fire1.g", "story.Fire1.i" } },
		},
	}
end

---------------------------------------------------------------- 2 The Dark Kiln
local KILNS = { "sun", "wave", "peak", "star" } -- the order on the door's frieze
local LAMPS = { "lampA", "lampB", "lampC" }
local function kilnFloor(x: number, z: number): string
	-- Two gutters of water beside the middle aisle: a wisp struck there does not burst.
	return if (x == 11 or x == 20) and z > 7 and z < 25 then "Pool" else "Stone"
end
-- Sends a wisp toward a lit kiln, and puts the kiln out when it gets there.
local function wisps(stage: any, dt: number, every: number, most: number)
	local lit = {}
	for _, id in KILNS do if stage:on(id) then table.insert(lit, stage.byId[id]) end end
	local n = 0
	for _, e in stage.foes do
		if e.kind ~= "Wisp" or e.f.state == "dead" then continue end
		n += 1
		if not e.quarry or not e.quarry.on then e.quarry = lit[1] and nearest(lit, e.f) or nil end
		if e.quarry and near(e.f, e.quarry, 4.5) then
			stage:set(e.quarry.id, false)
			stage:line("story.Fire2.out")
			e.f.hp, e.f.state = 0, "dead"
			e.gone = 0.01 -- it went up the chimney; no burst
		end
	end
	stage.data.wisp = (stage.data.wisp or every) - dt
	if stage.data.wisp <= 0 and #lit > 0 and n < most then
		stage.data.wisp = every
		local from = ({ { x = 0, z = 44 }, { x = -46, z = 0 }, { x = 46, z = 0 } })[math.floor(stage.rng() * 3) + 1]
		stage:spawnFoe({ kind = "Wisp" }, from).quarry = lit[math.floor(stage.rng() * #lit) + 1]
	end
end
local function lightKilns(stage: any, me: any): any
	local want = nil
	for _, id in KILNS do if not stage:on(id) then want = stage.byId[id]; break end end
	local wisp = nearest(stage.foes, me, function(e) return e.kind == "Wisp" and e.f.state ~= "dead" end)
	if stage.carry[me.id] and want then return { x = want.x, z = want.z, act = "stand" } end
	if wisp and wisp.quarry and near(wisp.f, wisp.quarry, 26) then return { x = wisp.f.x, z = wisp.f.z, act = "strike" } end
	return if want then { x = stage.byId.fire.x, z = stage.byId.fire.z, act = "strike" } else { x = 0, z = 0, act = "stand" }
end

---------------------------------------------------------------- 4 Lantern Bridge
local LANTERNS = { "lanternA", "lanternB", "lanternC" }
local function lit(stage: any): { any }
	local out = {}
	for _, id in LANTERNS do if stage:on(id) then table.insert(out, stage.byId[id]) end end
	return out
end
local function relight(stage: any) for _, id in LANTERNS do stage:set(id, true) end; stage.data.smother = {} end
-- Two enemies at a time go for a lantern; the others go for the player. A lantern goes out when one of
-- them has stood beside it for seven seconds. Every blow it takes there sets it back.
local SMOTHER = 7
local function smother(stage: any, dt: number)
	local on, busy = lit(stage), 0
	for _, e in stage.foes do
		if e.quarry and not e.quarry.on then e.quarry = nil end
		if e.quarry and e.f.state ~= "dead" then busy += 1 end
	end
	local s, beside = stage.data.smother, {} :: { [string]: boolean }
	for _, e in stage.foes do
		if e.kind == "Thrower" or e.f.state == "dead" then continue end
		if not e.quarry and #on > 0 and (busy < 2 or e.kind == "Wisp") then e.quarry = nearest(on, e.f); busy += 1 end
		if not e.quarry or not near(e.f, e.quarry, 6) then continue end
		local id = e.quarry.id
		if e.kind == "Wisp" then
			e.f.hp, e.f.state, e.gone = 0, "dead", 0.01
			s[id] = (s[id] or 0) + SMOTHER / 2
		elseif e.f.state == "idle" or e.f.state == "guard" then s[id] = (s[id] or 0) + dt
		else s[id] = math.max(0, (s[id] or 0) - dt * 3) end
		beside[id] = true
		if s[id] >= SMOTHER then
			s[id] = 0
			stage:set(id, false)
			stage:line(if #on > 1 then "story.Fire4.out" else "story.Fire4.dark")
			on = lit(stage)
		end
	end
	for id, v in s do if not beside[id] then s[id] = math.max(0, v - dt * 0.5) end end -- it burns up again
end
local function guardLanterns(stage: any, me: any): any
	local e = nearest(stage.foes, me, function(o) return o.f.state ~= "dead" and o.quarry ~= nil and near(o.f, o.quarry, 22) end)
	return if e then { x = e.f.x, z = e.f.z, act = "strike" } else { act = "fight" }
end
local function dark(stage: any): boolean return #lit(stage) == 0 end

---------------------------------------------------------------- 5 The Bellows Room
-- Three halls, one behind the other. Rows run east to west; the flame crosses water from perch to perch.
local function channels(_: number, z: number): string
	return if z == 4 or z == 5 or z == 7 or z == 8 or z == 15 or z == 16 or z == 23 or z == 24 then "Pool" else "Stone"
end
local BOARDS: { Parts.Board } = {
	{ start = "a1", goal = "a4", perches = { "a1", "a2", "a3", "a4" }, bellows = { aW = "east", aN = "north", aS = "east" } },
	{ start = "b1", goal = "b7", perches = { "b1", "b2", "b3", "b4", "b5", "b6", "b7" }, bellows = { bE = "west", bS1 = "north", bS2 = "north", bW = "east", bN = "south" } },
	{ start = "c1", goal = "c9", perches = { "c1", "c2", "c3", "c4", "c5", "c6", "c7", "c8", "c9" }, bellows = { cW1 = "east", cE1 = "west", cW2 = "east", cS1 = "north", cS2 = "north", cN1 = "north" } },
}
local BLOWS = {}
for _, b in BOARDS do for id, way in b.bellows do BLOWS[id] = way end end
local function perch(id: string, x: number, z: number, opens: string?): any return { id = id, kind = "brazier", x = x, z = z, by = "none", radius = 1.5, closes = opens } end
local function bellows(id: string, x: number, z: number): any return { id = id, kind = "lever", x = x, z = z, time = 0.6 } end
local function blowing(n: number, more: any): any
	local b = BOARDS[n]
	local step: any = {
		checkpoint = true, solved = function(stage) return stage:on(b.goal) and stage.since > 1 end,
		start = function(stage) Parts.flameTo(stage, b, b.start) end,
		used = function(stage, d) Parts.blow(stage, b, d.id) end,
		-- Wisps want the flame.
		each = function(stage)
			local flame = stage.byId[stage.data.flame]
			for _, e in stage.foes do
				if e.kind ~= "Wisp" or e.f.state == "dead" then continue end
				e.quarry = flame
				if near(e.f, flame, 4.5) then
					e.f.hp, e.f.state, e.gone = 0, "dead", 0.01
					Parts.flameTo(stage, b, b.start)
					stage:line("story.Fire5.out")
				end
			end
		end,
		solve = function(stage, me)
			local wisp = nearest(stage.foes, me, function(e) return e.kind == "Wisp" and e.f.state ~= "dead" and near(e.f, e.quarry or me, 20) end)
			if wisp then return { x = wisp.f.x, z = wisp.f.z, act = "strike" } end
			-- A person looks for a while before each gust: the way is not known in advance, as it is here.
			local d = stage.data
			if d.seen ~= d.flame then d.seen, d.think = d.flame, stage.t + 7 end
			-- Through the door first, when the bellows are in the next hall.
			local wall = 16 - 32 * (n - 2)
			if n > 1 and me.z > wall - 2 then return { x = 0, z = if math.abs(me.x) > 7 then math.max(me.z, wall + 4) else wall - 6, act = "stand", now = true } end
			if stage.t < d.think then return { x = me.x, z = me.z, act = "stand" } end
			local way = Parts.way(stage, b, d.flame)
			local o = way and stage.byId[way[1]]
			return if o then { x = o.x, z = o.z, act = "strike" } else nil
		end,
	}
	for k, v in more do step[k] = v end
	return step
end

---------------------------------------------------------------- 6 The Forge Twins
-- The mentor, whoever it is in this story, fights at the player's side.
local function mentor(stage: any)
	local home = stage.mine.sets[1].lead
	table.insert(stage.allies, stage:fighter("ally", {
		name = "story.mentor." .. home, level = 4, hp = 160, power = 0.3, look = "Mentor" .. home,
		kit = function() local own = Skills.of("skill", home, "basic"); return { sets = { { skills = { own[1], own[2] }, ult = "", lead = home, name = "" } } } end,
	}, 1, 1))
end
-- The hammer never stays with a smith who is beaten.
local function hammer(stage: any)
	-- Said again now and then: a player's screen may only just have made the bodies.
	if stage.t >= (stage.data.told or 0) then stage.data.told = stage.t + 1; stage:say("hammer", { to = stage.data.hammer }) end
	for _, b in stage.bosses do if b.f.state ~= "dead" and b.def.id == stage.data.hammer then return end end
	for _, b in stage.bosses do if b.f.state ~= "dead" then Parts.pass(b, b); return end end
end

---------------------------------------------------------------- 7 The Cold Furnace
-- The floor is nine plates, 36 studs across. A plate glows, then burns for a while.
local function plates(list: { number }): { any }
	local out = {}
	for _, n in list do table.insert(out, { x = ((n - 1) % 3 - 1) * 36, z = ((n - 1) // 3 - 1) * 36 - 18, fx = 0, fz = 1 }) end
	return out
end
local function heat(every: number, burn: number, turns: { { number } }): any
	return rest(every, { { id = "Heat", aim = function(b) b.data.turn = (b.data.turn or 0) % #turns + 1; return plates(turns[b.data.turn]) end, hit = lane(36, 18), delay = 2, opening = 0, damage = 12, guard = "no", element = "Fire", leave = { time = burn, dps = 6, radius = 17 } } })
end
-- Hot ground burns the guards as well.
local function scorch(stage: any, dt: number)
	for _, e in stage.foes do
		if e.f.state == "dead" then continue end
		for _, z in stage.nature.zones do
			if near(e.f, z, z.radius) then e.f.hp, e.f.burnT = math.max(1, e.f.hp - 8 * dt), 0.3; break end
		end
	end
end
local OVENS = { { x = -40, z = -44 }, { x = 40, z = -44 }, { x = -44, z = 20 }, { x = 44, z = 20 } }

---------------------------------------------------------------- 8 The Chimney
local function chimney(): any
	local t = Parts.trail(-36, 30, 50, "north")
	-- Around the wall, on ledges that give way.
	t:slab(20, 16, { look = "stone", safe = true })
	for i = 1, 5 do t:slab(8, 8, { gap = 6, up = 3, crumble = 1, side = if i % 2 == 0 then 4 else -4 }) end
	t:slab(12, 12, { gap = 6, up = 2, look = "stone", safe = true, side = 4 }):turn("east")
	for i = 1, 4 do t:slab(8, 8, { gap = 7, up = 3, crumble = 0.9, side = if i % 2 == 0 then 4 else -4 }) end
	t:slab(12, 12, { gap = 6, up = 2, look = "stone", safe = true }):turn("south")
	t:slab(8, 8, { gap = 7, up = 3, crumble = 0.8 }):slab(8, 8, { gap = 7, up = 3, crumble = 0.8 }):slab(8, 8, { gap = 7, up = 3, crumble = 0.8 })
	t:slab(12, 12, { gap = 6, up = 2, look = "stone", safe = true })
	-- Once more round, narrower: beams, and ledges that give way sooner.
	t:slab(18, 4, { gap = 6, up = 1, look = "dark" }):slab(9, 9, { gap = 6, up = 2 }):turn("west")
	for i = 1, 3 do t:slab(8, 8, { gap = 8, up = 3, crumble = 0.8, side = if i % 2 == 0 then 4 else -4 }) end
	t:slab(12, 12, { gap = 7, up = 2, look = "stone", safe = true })
	t:slab(20, 4, { gap = 6, look = "dark" }):slab(10, 10, { gap = 6, up = 2, look = "stone", safe = true }):turn("north")
	t:slab(8, 8, { gap = 8, up = 3, crumble = 0.7 }):slab(8, 8, { gap = 8, up = 3, crumble = 0.7 })
	t:slab(12, 12, { gap = 7, up = 2, look = "stone", safe = true }):turn("east")
	t:slab(40, 40, { gap = 5, up = 1, look = "stone", safe = true })
	local floor1 = t.last
	local r1, s1 = t:cut()
	-- Updrafts through the smoke shaft.
	local lifts = {}
	t:slab(10, 10, { gap = 6, up = 1, look = "iron" })
	table.insert(lifts, t:lift(26)); t:turn("north")
	t:slab(12, 9, { gap = 1, look = "stone", safe = true }):slab(8, 8, { gap = 7, up = 2 }):slab(10, 10, { gap = 7, look = "iron" })
	table.insert(lifts, t:lift(24)); t:turn("east")
	t:slab(12, 9, { gap = 1, look = "stone", safe = true }):slab(8, 8, { gap = 8, crumble = 0.9 }):slab(8, 8, { gap = 8, crumble = 0.9 }):slab(10, 10, { gap = 7, look = "iron" })
	table.insert(lifts, t:lift(28)); t:turn("south")
	t:slab(12, 9, { gap = 1, look = "stone", safe = true }):slab(8, 8, { gap = 8, up = 2 })
	t:slab(12, 12, { gap = 7, look = "stone", safe = true })
	-- Two draughts close together, with nothing solid between them.
	t:slab(8, 8, { gap = 8, up = 2, crumble = 0.9 }):slab(10, 10, { gap = 8, look = "iron" })
	table.insert(lifts, t:lift(26)); t:turn("west")
	t:slab(8, 8, { gap = 2, crumble = 1 }):slab(8, 8, { gap = 8, up = 2, crumble = 0.9 }):slab(10, 10, { gap = 8, look = "iron" })
	table.insert(lifts, t:lift(30)); t:turn("north")
	t:slab(12, 12, { gap = 1, look = "stone", safe = true })
	t:slab(40, 44, { gap = 5, up = 1, look = "stone", safe = true })
	local floor2 = t.last
	local r2, s2 = t:cut()
	-- Everything so far at once: a draught onto ledges that give way, a bucket, a beam, and up again.
	local mixed = {}
	t:turn("west")
	t:slab(10, 10, { gap = 6, up = 1, look = "iron" })
	table.insert(mixed, t:lift(24)); t:turn("north")
	t:slab(12, 9, { gap = 1, look = "stone", safe = true }):slab(8, 8, { gap = 8, up = 2, crumble = 0.8 }):slab(8, 8, { gap = 8, up = 2, crumble = 0.8, side = 4 })
	t:slab(8, 8, { gap = 8, look = "iron", side = -4, move = { x = 10, time = 5 } }):slab(12, 12, { gap = 8, up = 2, look = "stone", safe = true }):turn("east")
	t:slab(20, 4, { gap = 6, up = 1, look = "dark" }):slab(8, 8, { gap = 7, up = 2, crumble = 0.8 }):slab(8, 8, { gap = 8, up = 3, look = "iron", move = { y = 6, time = 5 } }):slab(8, 8, { gap = 8, up = 4, crumble = 0.8 }):slab(10, 10, { gap = 7, look = "iron" })
	table.insert(mixed, t:lift(28)); t:turn("south")
	t:slab(12, 9, { gap = 1, look = "stone", safe = true }):slab(8, 8, { gap = 8, up = 2, crumble = 0.8 }):slab(8, 8, { gap = 8, up = 3, crumble = 0.8 })
	t:slab(40, 40, { gap = 6, up = 2, look = "stone", safe = true })
	local floor3 = t.last
	local rm, sm = t:cut()
	-- Hanging coal buckets, embers, and the last draught out of the crater.
	local last = {}
	t:turn("west")
	t:slab(10, 10, { gap = 6, up = 2, look = "stone" }):turn("north")
	t:slab(8, 8, { gap = 8, look = "iron", move = { x = -10, time = 6 } }):slab(8, 8, { gap = 8, up = 2, look = "iron", move = { y = 6, time = 5 } })
	t:slab(12, 12, { gap = 8, up = 3, look = "stone", safe = true }):turn("east")
	t:slab(8, 8, { gap = 7, up = 3, crumble = 0.8 }):slab(8, 8, { gap = 8, up = 1, look = "iron", move = { z = 10, time = 5 } }):slab(8, 8, { gap = 8, up = 3, crumble = 0.8 }):slab(8, 8, { gap = 7, up = 3, crumble = 0.8 })
	t:slab(12, 12, { gap = 7, up = 2, look = "stone", safe = true }):turn("south")
	t:slab(8, 8, { gap = 8, look = "iron", move = { x = 10, time = 5 } }):slab(8, 8, { gap = 8, up = 3, crumble = 0.7 }):slab(8, 8, { gap = 7, up = 3, crumble = 0.7 })
	t:slab(10, 10, { gap = 7, look = "iron", safe = true })
	table.insert(last, t:lift(34)); t:turn("west")
	t:slab(26, 30, { gap = 1, look = "stone", safe = true })
	local rim = t.last
	local r3, s3 = t:cut()
	return {
		solids = t.solids, start = { { x = -36, y = 30, z = 42 }, { x = -32, y = 30, z = 42 } }, bottom = 14,
		steps = {
			{ objective = "story.Fire8.1", say = { "story.Fire8.a", "story.Fire8.b" }, hint = "story.Fire8.h1", flood = { from = 18, rate = 0 }, route = r1, spots = s1, reach = { x = floor1.x, y = floor1.y, z = floor1.z, r = 12 }, hazards = embers(5, 8) },
			{ objective = "story.Fire8.2", say = { "story.Fire8.c" }, hint = "story.Fire8.h2", checkpoint = true, at = on(floor1), flood = { from = floor1.y - 15, rate = 0 }, spawns = edges(floor1), each = ringOut(floor1), waves = { { { kind = "Dancer", count = 2 } }, { { kind = "Thrower", count = 1 }, { kind = "Wisp", count = 2 }, { kind = "Dancer", count = 1 } } } },
			{ objective = "story.Fire8.3", say = { "story.Fire8.d" }, hint = "story.Fire8.h3", checkpoint = true, at = on(floor1), flood = { from = floor1.y - 15, rate = 0 }, route = r2, spots = s2, lifts = lifts, reach = { x = floor2.x, y = floor2.y, z = floor2.z, r = 12 }, hazards = embers(5, 8) },
			{ objective = "story.Fire8.2", say = { "story.Fire8.i" }, hint = "story.Fire8.h2", checkpoint = true, at = on(floor2), flood = { from = floor2.y - 15, rate = 0 }, spawns = edges(floor2), each = ringOut(floor2), waves = { { { kind = "Hound", count = 3 } }, { { kind = "Warden", count = 1 }, { kind = "Hound", count = 2 } } } },
			{ objective = "story.Fire8.5", say = { "story.Fire8.j" }, hint = "story.Fire8.h1", checkpoint = true, at = on(floor2), flood = { from = floor2.y - 17, rate = 0 }, route = rm, spots = sm, lifts = mixed, reach = { x = floor3.x, y = floor3.y, z = floor3.z, r = 12 }, hazards = embers(4, 8) },
			{ objective = "story.Fire8.4", say = { "story.Fire8.e" }, hint = "story.Fire8.h4", checkpoint = true, at = on(floor3), flood = { from = floor3.y - 17, rate = 0 }, route = r3, spots = s3, lifts = last, reach = { x = rim.x, y = rim.y, z = rim.z, r = 9 }, hazards = embers(2.6, 9), after = { "story.Fire8.f", "story.Fire8.g" } },
		},
	}
end

---------------------------------------------------------------- The nine
local function chapter(n: number, kind: string, map: string, sky: string, more: any): any
	local id = "Fire" .. n
	local c: any = { id = id, temple = "Fire", index = n, kind = kind, name = "story." .. id .. ".name", map = "Fire/" .. map, sky = sky, goal = {}, lines = {}, start = { { x = 0, z = 44 }, { x = 6, z = 44 } },
		reward = { essence = if kind == "midboss" then 600 elseif kind == "guardian" then 1500 else 300, items = {} } }
	for k, v in more do c[k] = v end
	return c
end
local TROUGHS: { any } = {}
for i = 0, 5 do
	local a = math.rad(i * 60 + 30)
	table.insert(TROUGHS, { id = "trough" .. i + 1, kind = "trough", x = math.floor(math.sin(a) * 38), z = math.floor(math.cos(a) * 38), radius = 2, time = 8 })
end
local function splash(stage: any, d: any)
	if d.kind ~= "trough" or stage.data[d.id] and stage.t < stage.data[d.id] then return end
	stage.data[d.id] = stage.t + 8 -- empty until it has filled up again
	Parts.wet(stage, d.x * 0.68, d.z * 0.68, 14)
end
-- The water keeps running for a while, so that fire does not dry the place at once.
local function running(stage: any)
	for _, d in TROUGHS do
		local full = stage.data[d.id]
		if full and stage.t < full - 3 and stage.t >= (stage.data["run" .. d.id] or 0) then
			stage.data["run" .. d.id] = stage.t + 0.5
			Parts.wet(stage, d.x * 0.68, d.z * 0.68, 14)
		end
	end
end
local function puddle(stage: any, me: any): any
	local best, d0 = nil, math.huge
	for _, d in stage.devices do
		if d.kind == "trough" and Parts.isWet(stage, d.x * 0.68, d.z * 0.68) and stage.fight.arena:at(d.x * 0.68, d.z * 0.68).wet > 0.35 then
			local r = (d.x * 0.68 - me.x) ^ 2 + (d.z * 0.68 - me.z) ^ 2
			if r < d0 then best, d0 = { x = d.x * 0.68, z = d.z * 0.68, act = "stand" }, r end
		end
	end
	return best
end
local function lure(stage: any, me: any): any
	local boss = stage.boss
	if boss and Parts.isWet(stage, boss.f.x, boss.f.z) and boss.f.y < 2 then return { act = "fight" } end
	local p = puddle(stage, me)
	-- Hounds first, then the puddle; the big one follows.
	local pack = nearest(stage.foes, me, function(e) return e.f.state ~= "dead" and near(e.f, me, 12) end)
	if p then
		p.now = pack == nil
		return p
	end
	local d = nearest(stage.devices, me, function(o) return o.kind == "trough" and not o.on end)
	return if d then { x = d.x, z = d.z, act = "strike", now = pack == nil } else { act = "fight" }
end

return {
	chapter(1, "run", "AshRun", "evening", ashRun()),
	chapter(2, "puzzle", "DarkKiln", "evening", {
		ground = kilnFloor,
		solids = { { id = "door", x = 0, y = 16, z = -50, w = 22, d = 4, h = 16, look = "iron" }, { x = -36, y = 16, z = -50, w = 50, d = 4, h = 16, look = "basalt" }, { x = 36, y = 16, z = -50, w = 50, d = 4, h = 16, look = "basalt" } },
		devices = {
			{ id = "fire", kind = "brazier", x = 0, z = 30, on = true, gives = "flame", radius = 2 },
			{ id = "lampA", kind = "lantern", x = -16, z = 12, takes = "flame" }, { id = "lampB", kind = "lantern", x = 16, z = -6, takes = "flame" }, { id = "lampC", kind = "lantern", x = 0, z = -30, takes = "flame" },
			{ id = "sun", kind = "brazier", x = 40, z = 14, takes = "flame", radius = 3 }, { id = "wave", kind = "brazier", x = -40, z = 14, takes = "flame", radius = 3 },
			{ id = "peak", kind = "brazier", x = -34, z = -30, takes = "flame", radius = 3 }, { id = "star", kind = "brazier", x = 34, z = -30, takes = "flame", radius = 3 },
		},
		steps = {
			{ objective = "story.Fire2.1", say = { "story.Fire2.a", "story.Fire2.b" }, hint = "story.Fire2.h1", all = LAMPS, solve = function(stage, me)
				local d = if stage.carry[me.id] then nearest(stage.devices, me, function(o) return table.find(LAMPS, o.id) ~= nil and not o.on end) else stage.byId.fire
				return { x = d.x, z = d.z, act = if d.id == "fire" then "strike" else "stand" }
			end },
			{ objective = "story.Fire2.2", say = { "story.Fire2.c" }, hint = "story.Fire2.h2", waves = { { { kind = "Brawler", count = 2 }, { kind = "Thrower", count = 1 } } }, spawns = { { x = -30, z = -20 }, { x = 30, z = -20 }, { x = 0, z = -36 } } },
			{ objective = "story.Fire2.3", say = { "story.Fire2.d", "story.Fire2.e" }, hint = "story.Fire2.h3", checkpoint = true, order = KILNS, solve = lightKilns, each = function(stage, dt) wisps(stage, dt, 7.5, 3) end,
				stream = { of = { { kind = "Brawler" }, { kind = "Hound" } }, alive = 1, every = 30, first = 25 } },
			{ objective = "story.Fire2.4", say = { "story.Fire2.f" }, hint = "story.Fire2.h4", checkpoint = true, solve = lightKilns, start = function(stage) for _, id in KILNS do stage:set(id, true) end; stage.data.open = 0 end,
				-- The door only rises while all four burn.
				each = function(stage, dt)
					wisps(stage, dt, 6.5, 3)
					for _, id in KILNS do if not stage:on(id) then return end end
					stage.data.open += dt
				end,
				solved = function(stage) return stage.data.open >= 60 end, done = function(stage) stage:solid("door", false) end, after = { "story.Fire2.g" } },
		},
	}),
	chapter(3, "midboss", "Kennels", "dusk", {
		ground = stone, devices = TROUGHS, reward = { essence = 600, items = { "look:CinderTrail" } },
		steps = {
			{ objective = "story.Fire3.1", say = { "story.Fire3.a" }, hint = "story.Fire3.h0", used = splash, spawns = { { x = -44, z = -20 }, { x = 44, z = -20 }, { x = 0, z = -46 } }, waves = { { { kind = "Hound", count = 3 } }, { { kind = "Brawler", count = 1 }, { kind = "Hound", count = 3 } }, { { kind = "Warden", count = 1 }, { kind = "Hound", count = 2 } } }, after = { "story.Fire3.b", "story.Fire3.c" } },
			{ objective = "story.Fire3.2", boss = Parts.KennelMaster, used = splash, each = running, solve = lure, after = { "story.Fire3.d", "story.Fire3.e" } },
		},
	}),
	chapter(4, "fight", "LanternBridge", "dusk", {
		solids = { { x = 0, y = 40, z = 0, w = 36, d = 150, h = 5, look = "stone" }, { x = -17.4, y = 43, z = 0, w = 1.2, d = 150, h = 3, look = "stone" }, { x = 17.4, y = 43, z = 0, w = 1.2, d = 150, h = 3, look = "stone" } }, bottom = 14, start = { { x = 0, y = 40, z = 64 }, { x = 6, y = 40, z = 64 } },
		devices = { { id = "lanternA", kind = "lantern", x = -9, y = 40, z = 40 }, { id = "lanternB", kind = "lantern", x = 9, y = 40, z = 4 }, { id = "lanternC", kind = "lantern", x = -9, y = 40, z = -32 } },
		steps = {
			{ objective = "story.Fire4.1", say = { "story.Fire4.a", "story.Fire4.b" }, hint = "story.Fire4.h1", all = LANTERNS, solve = strikes(LANTERNS), spawns = { { x = -8, z = -50 }, { x = 8, z = -50 }, { x = 0, z = -20 } }, waves = { { { kind = "Brawler", count = 2 }, { kind = "Dancer", count = 1 } } } },
			{ objective = "story.Fire4.2", say = { "story.Fire4.c" }, hint = "story.Fire4.h1", checkpoint = true, at = { { x = 0, y = 40, z = 10 }, { x = 5, y = 40, z = 10 } }, time = 80, start = relight, each = smother, lost = dark, solve = guardLanterns, spawns = { { x = -10, z = -68 }, { x = 0, z = -68 }, { x = 10, z = -68 } },
				stream = { of = { { kind = "Hound" }, { kind = "Brawler" } }, alive = 3, every = 8 } },
			{ objective = "story.Fire4.3", say = { "story.Fire4.d" }, hint = "story.Fire4.h2", checkpoint = true, at = { { x = 0, y = 40, z = 10 }, { x = 5, y = 40, z = 10 } }, time = 80, start = relight, each = smother, lost = dark, solve = guardLanterns, spawns = { { x = -8, z = -68 }, { x = 8, z = -68 }, { x = -8, z = 68 }, { x = 8, z = 68 } },
				stream = { of = { { kind = "Brawler" }, { kind = "Dancer" }, { kind = "Thrower" }, { kind = "Hound" } }, alive = 3, every = 8 } },
			{ objective = "story.Fire4.4", say = { "story.Fire4.e" }, hint = "story.Fire4.h3", checkpoint = true, at = { { x = 0, y = 40, z = 10 }, { x = 5, y = 40, z = 10 } }, time = 80, start = relight, each = smother, lost = dark, solve = guardLanterns, spawns = { { x = -12, z = 20 }, { x = 12, z = -14 }, { x = 12, z = 22 }, { x = -12, z = -50 }, { x = 0, z = -68 } },
				stream = { of = { { kind = "Wisp" }, { kind = "Wisp" }, { kind = "Warden" }, { kind = "Dancer" } }, alive = 4, every = 6.5 }, after = { "story.Fire4.f" } },
		},
	}),
	chapter(5, "puzzle", "BellowsRoom", "evening", {
		scene = { bellows = BLOWS }, ground = channels, start = { { x = 0, z = 52 }, { x = 6, z = 52 } },
		solids = {
			{ x = -33, y = 14, z = 16, w = 46, d = 3, h = 14, look = "brick" }, { x = 33, y = 14, z = 16, w = 46, d = 3, h = 14, look = "brick" }, { id = "door1", x = 0, y = 14, z = 16, w = 20, d = 3, h = 14, look = "iron" },
			{ x = -33, y = 14, z = -16, w = 46, d = 3, h = 14, look = "brick" }, { x = 33, y = 14, z = -16, w = 46, d = 3, h = 14, look = "brick" }, { id = "door2", x = 0, y = 14, z = -16, w = 20, d = 3, h = 14, look = "iron" },
		},
		devices = {
			perch("a1", -30, 44), perch("a2", 0, 44), perch("a3", 0, 24), perch("a4", 30, 24, "door1"), bellows("aW", -50, 44), bellows("aN", 0, 53), bellows("aS", -50, 24),
			perch("b1", 30, 6), perch("b2", -30, 6), perch("b3", 0, 6), perch("b4", 0, -8), perch("b5", -30, -8), perch("b6", 15, -8), perch("b7", 42, -8, "door2"),
			bellows("bE", 51, 6), bellows("bS1", 0, 12), bellows("bS2", -30, 12), bellows("bW", -51, -8), bellows("bN", -30, -14),
			perch("c1", -36, -24), perch("c2", -12, -24), perch("c3", 24, -24), perch("c4", -36, -38), perch("c5", -4, -38), perch("c6", 24, -38), perch("c7", -36, -50), perch("c8", -12, -50), perch("c9", 24, -50),
			bellows("cW1", -52, -24), bellows("cE1", 52, -38), bellows("cW2", -52, -50), bellows("cS1", 24, -19), bellows("cS2", -36, -19), bellows("cN1", -12, -19),
		},
		steps = {
			blowing(1, { objective = "story.Fire5.1", say = { "story.Fire5.a", "story.Fire5.b" }, hint = "story.Fire5.h1" }),
			blowing(2, { objective = "story.Fire5.2", say = { "story.Fire5.c" }, hint = "story.Fire5.h2", spawns = { { x = -40, z = 0 }, { x = 40, z = 0 } }, stream = { of = { { kind = "Brawler" }, { kind = "Dancer" } }, alive = 1, every = 16, first = 6 } }),
			blowing(3, { objective = "story.Fire5.3", say = { "story.Fire5.d" }, hint = "story.Fire5.h3", spawns = { { x = -44, z = -30 }, { x = 44, z = -30 } }, stream = { of = { { kind = "Wisp" }, { kind = "Wisp" }, { kind = "Brawler" } }, alive = 2, every = 11, first = 8 }, after = { "story.Fire5.e", "story.Fire5.f" } }),
		},
	}),
	chapter(6, "midboss", "Forge", "evening", { ground = stone, reward = { essence = 600, items = { "look:HammerPose" } },
		steps = {
			{ objective = "story.Fire6.1", say = { "story.Fire6.a", "story.Fire6.b" }, hint = "story.Fire6.h0", start = mentor, spawns = { { x = -40, z = -36 }, { x = 40, z = -36 }, { x = 0, z = -46 } }, waves = { { { kind = "Brawler", count = 3 } }, { { kind = "Warden", count = 1 }, { kind = "Dancer", count = 2 }, { kind = "Thrower", count = 1 } } } },
			{ objective = "story.Fire6.2", say = { "story.Fire6.c" }, bosses = Parts.Twins, spawns = { { x = -18, z = -20 }, { x = 18, z = -20 } }, start = function(stage) mentor(stage); stage.data.hammer = ""; hammer(stage) end, each = hammer, after = { "story.Fire6.d", "story.Fire6.e" } },
		},
	}),
	chapter(7, "fight", "ColdFurnace", "evening", {
		ground = stone,
		steps = {
			{ objective = "story.Fire7.1", say = { "story.Fire7.a", "story.Fire7.b" }, hint = "story.Fire7.h1", spawns = OVENS, each = scorch, hazards = heat(3.5, 4, { { 1, 2, 3 }, { 4, 5, 6 }, { 7, 8, 9 } }), waves = { { { kind = "Warden", count = 2 } }, { { kind = "Warden", count = 1 }, { kind = "Thrower", count = 1 } }, { { kind = "Warden", count = 2 }, { kind = "Brawler", count = 1 } } } },
			{ objective = "story.Fire7.2", say = { "story.Fire7.c" }, hint = "story.Fire7.h2", checkpoint = true, spawns = OVENS, each = scorch, hazards = heat(3, 4.5, { { 1, 3, 5, 7, 9 }, { 2, 4, 6, 8 } }), waves = { { { kind = "Warden", count = 1 }, { kind = "Dancer", count = 1 } }, { { kind = "Warden", count = 2 } }, { { kind = "Warden", count = 1 }, { kind = "Thrower", count = 2 } } } },
			{ objective = "story.Fire7.3", say = { "story.Fire7.d" }, hint = "story.Fire7.h3", checkpoint = true, spawns = OVENS, each = scorch,
				-- One cool plate, and the next is always beside it.
				hazards = heat(2.6, 3.4, { { 1, 2, 3, 4, 6, 7, 8, 9 }, { 1, 2, 3, 4, 5, 7, 8, 9 }, { 1, 2, 3, 4, 5, 6, 7, 8 }, { 1, 2, 3, 4, 5, 6, 7, 9 }, { 1, 2, 3, 4, 5, 6, 8, 9 }, { 1, 2, 3, 5, 6, 7, 8, 9 }, { 2, 3, 4, 5, 6, 7, 8, 9 }, { 1, 3, 4, 5, 6, 7, 8, 9 } }),
				waves = { { { kind = "Warden", count = 2 } }, { { kind = "Warden", count = 1 }, { kind = "Dancer", count = 1 } }, { { kind = "Warden", count = 1 }, { kind = "Brawler", count = 2 } } }, after = { "story.Fire7.e", "story.Fire7.f" } },
		},
	}),
	chapter(8, "run", "Chimney", "evening", chimney()),
	chapter(9, "guardian", "Roost", "evening", {
		ground = stone, start = { { x = 0, z = 36 }, { x = 6, z = 36 } },
		steps = { { objective = "story.Fire9.1", say = { "story.Fire9.a", "story.Fire9.b", { who = "guardian", key = "story.Fire9.c" } }, boss = Parts.Firebird, after = { { who = "guardian", key = "story.Fire9.d" }, "story.Fire9.e", { who = "guardian", key = "story.Fire9.f" } } } },
	}),
} :: { Stage.Chapter }
