--!strict
-- Building blocks of Tidewatch's chapters: places made of many solids, and small helpers.
-- Owner: the water temple's agent. The chapters themselves are in Water.luau, the bosses in WaterBosses.luau.
local Parts = {}

---------------------------------------------------------------- Helpers
-- Calls fn(cell, x, z) for every cell of the arena floor.
function Parts.cells(stage: any, fn: (any, number, number) -> ())
	local a = stage.fight.arena
	for i, c in a.cells do
		local x, z = a:centre(i)
		fn(c, x, z)
		a.dirty[i] = true
	end
end
-- Once every `every` seconds of a step.
function Parts.tick(stage: any, dt: number, every: number): boolean return stage.since % every < dt end
-- Standing water where `deep(x, z)` is true and nothing is built over it: eels can come up there.
function Parts.soak(stage: any, deep: (number, number) -> boolean)
	Parts.cells(stage, function(c, x, z)
		c.wet = if deep(x, z) and (stage.course:floor(x, z, stage.t, 1e3) or 0) < 0.1 then 1 else 0
		c.mud = 0
	end)
end
function Parts.within(r: { number }, x: number, z: number): boolean return x >= r[1] and x <= r[3] and z >= r[2] and z <= r[4] end
-- An enemy thrown up onto a ledge or a shelf hops down to the nearest player after a moment: enemies do not
-- walk off an edge by themselves, and nobody could reach it there.
function Parts.fetch(stage: any, dt: number)
	for _, e in stage.foes do
		local f = e.f
		local near, d0 = nil, math.huge
		for _, o in stage:living() do
			local d = (o.x - f.x) ^ 2 + (o.z - f.z) ^ 2
			if d < d0 then near, d0 = o, d end
		end
		e.above = if near and f.state == "idle" and f.grounded and f.y > near.y + 6 then (e.above or 0) + dt else 0
		if e.above > 2 and near then
			local d = math.max(1, math.sqrt(d0))
			stage.world.place(f.id, f.x + (near.x - f.x) / d * 1.5, f.y + 0.6, f.z + (near.z - f.z) / d * 1.5)
			e.above = 1.8
		end
	end
end
-- What the test player does with a row of devices: the first one that is not on.
function Parts.next(stage: any, ids: { string }): any
	for _, id in ids do
		local d = stage.byId[id]
		if not d.on then return { x = d.x, z = d.z, act = "strike" } end
	end
	return nil
end

---------------------------------------------------------------- Chapter 1: the sandbar, four low terraces of sand
Parts.BAR = { { y = 1, w = 88, d = 74 }, { y = 2, w = 64, d = 54 }, { y = 3, w = 44, d = 37 }, { y = 4, w = 26, d = 22 } }
function Parts.bar(): { any }
	local out: { any } = {}
	for i, t in Parts.BAR do
		-- Three turned slabs make a rounded edge.
		for n, turn in { 8, 68, 128 } do table.insert(out, { x = (i - 1) * 1.5, y = t.y, z = -(i - 1) * 1.2, w = t.w * (1 - n * 0.02), d = t.d * 0.62, h = 1.6, turn = turn + i * 9, look = "sand" }) end
	end
	return out
end

---------------------------------------------------------------- Chapter 3: stair shafts and the halls between them
-- Corners of a shaft, 34 studs apart, in the order they are climbed.
local CORNER = { { 17, 17 }, { -17, 17 }, { -17, -17 }, { 17, -17 } }
Parts.PLUG = 3 -- blows an ice plug takes
Parts.SHAFTS = {
	{ z = 0, y = 20, flights = { "stair", "stair", "stair", "stair", "stair" }, plugs = { 2, 4 } },
	{ z = -92, y = 65, flights = { "stair", "broken", "thin", "stair", "broken" }, plugs = { 2, 4 }, guard = "Dancer" },
	{ z = -184, y = 110, flights = { "broken", "stair", "drift", "stair", "thin" }, plugs = { 2, 4 }, guard = "Brawler" },
	{ z = -276, y = 155, flights = { "stair", "thin", "stair", "drift", "stair" }, plugs = { 1, 3, 5 } },
}
Parts.RISE = 9 -- of one flight
local function corner(s: any, n: number): (number, number, number)
	local c = CORNER[(n + 1 - 1) % 4 + 1] -- flight 1 starts at the second corner
	return c[1], s.y + (n - 1) * Parts.RISE, s.z + c[2]
end
function Parts.top(s: any): number return s.y + #s.flights * Parts.RISE end
-- Fills solids and devices, and gives each shaft its route and safe spots.
function Parts.stairs(): ({ any }, { any }, { any })
	local solids: { any }, devices: { any }, ways: { any } = {}, {}, {}
	local spots: { any } = {} -- one list for the whole stair, so the count goes on from shaft to shaft
	for k, s in Parts.SHAFTS do
		local route: { any } = {}
		local before = ways[k - 1]
		if before then -- on from the hall below
			table.insert(route, { x = 0, y = s.y, z = before.hall.z })
			table.insert(route, { x = -17, y = s.y, z = before.hall.z - 21 })
		end
		for n = 1, #s.flights + 1 do
			local x, y, z = corner(s, n)
			table.insert(solids, { x = x, y = y, z = z, w = 10, d = 10, h = 3, look = "marble" })
			table.insert(route, { x = x, y = y, z = z })
			if n % 2 == 1 then table.insert(spots, { x = x, y = y, z = z, r = 6 }) end
			local kind = s.flights[n]
			if not kind then continue end
			local x2, _, z2 = corner(s, n + 1)
			local ux, uz = (x2 - x) / 34, (z2 - z) / 34
			local function put(along: number, up: number, long: number, more: any)
				local solid: any = { x = x + ux * along, y = y + up, z = z + uz * along, w = if ux ~= 0 then long else 9, d = if ux ~= 0 then 9 else long, h = 2, look = "slate" }
				for key, v in more do solid[key] = v end
				table.insert(solids, solid)
			end
			if kind == "stair" then
				for i = 1, 8 do put(5 + (i - 0.5) * 3, i, 3.2, {}) end
			elseif kind == "broken" or kind == "thin" then -- one ledge left in the middle; of ice, it gives way
				put(17, 4.5, 9, if kind == "thin" then { look = "ice", crumble = 0.9 } else {})
				table.insert(route, { x = x + ux * 17, y = y + 4.5, z = z + uz * 17 })
			elseif kind == "drift" then -- a floe that rises and sinks beside the stair
				put(17, 1, 11, { look = "ice", move = { y = 6, time = 5 } })
				table.insert(route, { x = x + ux * 17, y = y + 4, z = z + uz * 17 })
			end
			if table.find(s.plugs, n) then
				-- An ice plug across the way out of the corner.
				local id = "plug" .. k .. n
				local px, pz = x + ux * 6.4, z + uz * 6.4
				table.insert(solids, { id = id, x = px, y = y + 11, z = pz, w = if ux ~= 0 then 2.4 else 14, d = if ux ~= 0 then 14 else 2.4, h = 11, look = "ice" })
				table.insert(devices, { id = id, kind = "none", x = px, y = y, z = pz, radius = 2 })
			end
		end
		-- The hall at the top: 44 by 44, the next shaft starts at its far edge.
		local y = Parts.top(s)
		local _, _, zEnd = corner(s, #s.flights + 1)
		local hall = { x = 0, y = y, z = zEnd - 29 }
		table.insert(solids, { x = hall.x, y = y, z = hall.z, w = 50, d = 48, h = 4, look = "marble" })
		for _, side in { -1, 1 } do table.insert(solids, { x = 28 * side, y = y + 14, z = hall.z, w = 3, d = 48, h = 18, look = "stone" }) end
		table.insert(spots, { x = 0, y = y, z = hall.z + 12, r = 14 })
		table.insert(route, { x = -17, y = y, z = hall.z + 20 }); table.insert(route, { x = 0, y = y, z = hall.z })
		table.insert(ways, { route = route, spots = spots, hall = hall, shaft = s, n = k })
	end
	return solids, devices, ways
end
-- The plugs of shaft `k`, whole again when an attempt starts.
function Parts.plugStep(way: any): any
	local s, k = way.shaft, way.n
	local ids = {}
	for _, n in s.plugs do table.insert(ids, "plug" .. k .. n) end
	return Parts.breakable(ids, Parts.PLUG, if s.guard then function(stage, d) stage:spawnFoe({ kind = s.guard }, { x = d.x, z = d.z }) end else nil)
end

---------------------------------------------------------------- Chapter 5: four rooms round a cross of walls
-- The koi swims from door to door. Its way through each room, and who waits there, at which part of it.
Parts.ROOMS = {
	{ way = { { x = 30, z = 46 }, { x = 44, z = 30 }, { x = 18, z = 20 }, { x = 30, z = 5 } }, at = { { x = 24, z = 48 }, { x = 18, z = 48 } },
		wait = { { s = 0.08, foes = { "Brawler", "Brawler" }, x = 30, z = 24 }, { s = 0.6, foes = { "Dancer" }, x = 14, z = 12 } } },
	{ way = { { x = 30, z = 5 }, { x = 30, z = -10 }, { x = 46, z = -26 }, { x = 28, z = -44 }, { x = 5, z = -30 } }, at = { { x = 28, z = 6 }, { x = 33, z = 6 } },
		wait = { { s = 0.15, foes = { "Thrower", "Thrower" }, x = 18, z = -44 }, { s = 0.65, foes = { "Warden" }, x = 14, z = -18 } } },
	{ way = { { x = 5, z = -30 }, { x = -14, z = -30 }, { x = -30, z = -46 }, { x = -46, z = -28 }, { x = -30, z = -5 } }, at = { { x = 6, z = -28 }, { x = 6, z = -33 } },
		wait = { { s = 0.15, foes = { "Eel", "Eel" }, x = -30, z = -30 }, { s = 0.65, foes = { "Crab", "Eel" }, x = -20, z = -14 } } },
	{ way = { { x = -30, z = -5 }, { x = -30, z = 12 }, { x = -46, z = 26 }, { x = -16, z = 34 }, { x = -30, z = 48 } }, at = { { x = -28, z = -6 }, { x = -33, z = -6 } },
		wait = { { s = 0.12, foes = { "Warden", "Thrower" }, x = -20, z = 26 }, { s = 0.6, foes = { "Brawler", "Dancer" }, x = -44, z = 46 } } },
} :: { any }
function Parts.library(): { any }
	local out: { any } = {}
	-- The cross, with a door in each arm.
	local function wall(x: number, z: number, w: number, d: number) table.insert(out, { x = x, y = 16, z = z, w = w, d = d, h = 16, look = "marble" }) end
	wall(12, 0, 24, 3); wall(48, 0, 24, 3); wall(-12, 0, 24, 3); wall(-48, 0, 24, 3)
	wall(0, -12, 3, 24); wall(0, -48, 3, 24); wall(0, 30, 3, 60)
	table.insert(out, { id = "door1", x = 30, y = 13, z = 0, w = 12, d = 2, h = 13, look = "wood" })
	table.insert(out, { id = "door2", x = 0, y = 13, z = -30, w = 2, d = 12, h = 13, look = "wood" })
	table.insert(out, { id = "door3", x = -30, y = 13, z = 0, w = 12, d = 2, h = 13, look = "wood" })
	-- Shelves, two in each room but the flooded one, which has reading tables to stand on.
	for _, s in { { 32, 34, 16, 0 }, { 50, 14, 10, 90 }, { 34, -30, 12, 90 }, { 14, -30, 10, 90 }, { -32, 36, 14, 0 }, { -50, 14, 10, 90 } } do
		table.insert(out, { x = s[1], y = 11, z = s[2], w = s[3], d = 3, h = 11, turn = s[4], look = "dark" })
	end
	for _, s in { { -30, -30 }, { -14, -48 }, { -46, -14 } } do table.insert(out, { x = s[1], y = 1.1, z = s[2], w = 11, d = 7, h = 1.1, look = "wood" }) end
	table.insert(out, { x = -30, y = 0.8, z = -30, w = 56, d = 56, h = 0.8, water = 0.25, look = "water" })
	return out
end

---------------------------------------------------------------- Chapter 6: three channels, and ice that comes and goes
-- Channels run east to west across the hall, z from and to. Everything between them is stone.
Parts.CHANNELS = { { 20, 36 }, { -12, 8 }, { -44, -28 } }
Parts.ISLET = { x = 0, z = -36, r = 6 } -- in the middle of the last one
function Parts.deep(x: number, z: number): boolean
	if math.abs(x) < Parts.ISLET.r and math.abs(z - Parts.ISLET.z) < 4 then return false end
	for _, c in Parts.CHANNELS do if z > c[1] and z < c[2] then return true end end
	return false
end
-- What each bell freezes and each mirror thaws. Icefalls are doors of ice: they have to be thawed.
Parts.COLD = {
	bell1 = { freeze = { "a1", "a2" } },
	bell2 = { freeze = { "b1", "b2", "b3", "fall1" } }, mirror1 = { thaw = { "b2", "fall1" } }, bell3 = { freeze = { "b2" } },
	bell4 = { freeze = { "c1", "fall2" } }, mirror2 = { thaw = { "c1", "fall2" } }, bell5 = { freeze = { "c2" } },
} :: { [string]: any }
Parts.TILES = { a1 = { 0, 32 }, a2 = { 0, 24 }, b1 = { 0, 5 }, b2 = { 0, -2 }, b3 = { 0, -9 }, c1 = { 0, -30 }, c2 = { 0, -42 } } :: { [string]: { number } }
function Parts.mirrors(): { any }
	local out: { any } = {}
	for id, t in Parts.TILES do
		local deep = if string.sub(id, 1, 1) == "a" then 9 elseif string.sub(id, 1, 1) == "b" then 7.6 else 5
		table.insert(out, { id = id, x = t[1], y = 0.6, z = t[2], w = 11, d = deep, h = 1.4, off = true, look = "ice" })
	end
	table.sort(out, function(p, q) return p.id < q.id end)
	-- Walls on the far banks, each with an icefall in its gate.
	for i, z in { -14.5, -47 } do
		for _, s in { -1, 1 } do table.insert(out, { x = s * 33, y = 14, z = z, w = 52, d = 2.4, h = 14, look = "marble" }) end
		table.insert(out, { id = "fall" .. i, x = 0, y = 13, z = z, w = 14, d = 2, h = 13, look = "ice" })
	end
	return out
end

---------------------------------------------------------------- Chapter 8: the glass tunnel
-- Six stretches, each of straight pieces { direction, length, floor }, and an air pocket at the end.
-- Floor: "glass" whole, "gaps" with panes missing, "thin" with panes that fall when stepped on.
Parts.STRETCHES = {
	{ { "n", 64, "glass" }, { "e", 64, "glass" }, { "n", 40, "gaps" } },
	{ { "n", 40, "gaps" }, { "w", 64, "thin" }, { "n", 64, "glass" } },
	{ { "n", 64, "thin" }, { "w", 52, "gaps" }, { "n", 52, "thin" } },
	{ { "n", 40, "glass" }, { "e", 76, "gaps" }, { "n", 64, "thin" } },
	{ { "n", 64, "thin" }, { "e", 52, "thin" }, { "n", 64, "gaps" } },
	{ { "n", 52, "gaps" }, { "w", 76, "thin" }, { "n", 64, "thin" } },
} :: { any }
local WAY = { n = { 0, -1 }, e = { 1, 0 }, w = { -1, 0 } } :: { [string]: { number } }
Parts.HATCH = 2 -- blows a hatch takes
function Parts.tunnel(): ({ any }, { any }, { any })
	local solids: { any }, devices: { any }, runs: { any }, spots: { any } = {}, {}, {}, {}
	local x, y, z = 0, 60, 0
	local function pocket(k: number) -- a round room of brass and glass, 34 across
		table.insert(solids, { x = x, y = y, z = z - 17, w = 34, d = 34, h = 3, look = "tile" })
		for _, s in { -1, 1 } do
			table.insert(solids, { x = x + s * 18.5, y = y + 14, z = z - 17, w = 2, d = 36, h = 17, look = "glass" })
			for _, zz in { z + 0.5, z - 34.5 } do table.insert(solids, { x = x + s * 13, y = y + 14, z = zz, w = 10, d = 1.4, h = 17, look = "glass" }) end
		end
		table.insert(spots, { x = x, y = y, z = z - 8, r = 10 })
		runs[k].pocket = { x = x, y = y, z = z - 17 }
		z -= 34
	end
	runs[0] = { hatches = {} }
	pocket(0)
	for k, pieces in Parts.STRETCHES do
		local run: any = { hatches = {}, route = { { x = x, y = y, z = z + 17 }, { x = x, y = y, z = z + 2 } } }
		runs[k] = run
		-- The door out of the pocket: a hatch as well.
		local function hatch(hx: number, hz: number, along: string, off: number)
			local id = "hatch" .. k .. (#run.hatches + 1)
			table.insert(run.hatches, id)
			local d = WAY[along]
			local px, pz = hx + d[1] * off, hz + d[2] * off
			table.insert(solids, { id = id, x = px, y = y + 12, z = pz, w = if d[1] ~= 0 then 1.6 else 15, d = if d[1] ~= 0 then 15 else 1.6, h = 12, look = "iron" })
			table.insert(devices, { id = id, kind = "none", x = px, y = y, z = pz, radius = 2 })
		end
		for n, p in pieces do
			local d = WAY[p[1]]
			local long: number, floor: string = p[2], p[3]
			local along = 0
			local panes = math.floor(long / 12 + 0.5)
			local each = long / panes
			for i = 1, panes do
				local mid = along + each / 2
				local short = floor == "gaps" and i % 2 == 0 and i < panes
				if not short then
					local thin = floor == "thin" and i % 2 == 0 and i < panes
					local w = if floor == "gaps" then each + 3 else each - (if thin then 1 else 0)
					table.insert(solids, { x = x + d[1] * mid, y = y, z = z + d[2] * mid, w = if d[1] ~= 0 then w else 12, d = if d[1] ~= 0 then 12 else w, h = 1.6, look = if thin then "ice" else "glass", crumble = if thin then 0.8 else nil })
					table.insert(run.route, { x = x + d[1] * mid, y = y, z = z + d[2] * mid })
				end
				along += each
			end
			if n == 2 then hatch(x, z, p[1], long * 0.5) elseif n == 1 then hatch(x, z, p[1], 2) end
			-- The glass walls, one piece a side.
			for _, s in { -1, 1 } do
				local side = s * 7
				local from, to = if n == 1 then 0 else 7, long - (if n == #pieces then 0 else 7)
				local mid = (from + to) / 2
				table.insert(solids, { x = x + d[1] * mid + d[2] * side, y = y + 12, z = z + d[2] * mid + d[1] * side, w = if d[1] ~= 0 then to - from else 1, d = if d[1] ~= 0 then 1 else to - from, h = 14, look = "glass" })
			end
			x += d[1] * long; z += d[2] * long
			if n < #pieces then
				-- A corner of brass, open on two sides. The tunnel falls or climbs by a step at each.
				local turn = pieces[n + 1]
				local e = WAY[turn[1]]
				table.insert(solids, { x = x, y = y, z = z, w = 14, d = 14, h = 2, look = "tile" })
				table.insert(solids, { x = x + d[1] * 7, y = y + 12, z = z + d[2] * 7, w = if d[1] ~= 0 then 1 else 14, d = if d[1] ~= 0 then 14 else 1, h = 14, look = "glass" })
				table.insert(solids, { x = x - e[1] * 7, y = y + 12, z = z - e[2] * 7, w = if e[1] ~= 0 then 1 else 14, d = if e[1] ~= 0 then 14 else 1, h = 14, look = "glass" })
				table.insert(run.route, { x = x, y = y, z = z })
				table.insert(spots, { x = x, y = y, z = z, r = 7 })
			end
		end
		table.insert(run.route, { x = x, y = y, z = z - 8 })
		pocket(k)
	end
	for _, r in runs do r.spots = spots end
	return solids, devices, runs
end

---------------------------------------------------------------- Things that break after a few blows: ice plugs and hatches
-- Fields for a step in which `ids` have to be broken; each closes the solid of the same name.
function Parts.breakable(ids: { string }, blows: number, broken: ((any, any) -> ())?): any
	return {
		start = function(stage: any)
			stage.data.hits = {}
			for _, id in ids do stage:solid(id, true); stage:set(id, false) end
		end,
		used = function(stage: any, d: any)
			local hits = stage.data.hits
			if not hits or not table.find(ids, d.id) then return end
			hits[d.id] = (hits[d.id] or 0) + 1
			stage:set(d.id, true, hits[d.id]) -- the state is the number of cracks
			if hits[d.id] == blows then
				stage:solid(d.id, false)
				if broken then broken(stage, d) end
			end
		end,
		solve = function(stage: any, me: any): any
			for _, id in ids do
				local d = stage.byId[id]
				if (stage.data.hits[id] or 0) < blows and math.abs(me.y - d.y) < 2 and (me.x - d.x) ^ 2 + (me.z - d.z) ^ 2 < 90 then return { x = d.x, z = d.z, act = "strike" } end
			end
			return nil
		end,
	}
end
return Parts
