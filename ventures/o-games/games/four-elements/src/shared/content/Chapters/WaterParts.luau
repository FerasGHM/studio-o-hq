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
			if hits[d.id] == Parts.PLUG then
				stage:solid(d.id, false)
				if s.guard then stage:spawnFoe({ kind = s.guard }, { x = d.x, z = d.z }) end
			end
		end,
		solve = function(stage: any, me: any): any
			for _, id in ids do
				local d = stage.byId[id]
				if (stage.data.hits[id] or 0) < Parts.PLUG and math.abs(me.y - d.y) < 2 and (me.x - d.x) ^ 2 + (me.z - d.z) ^ 2 < 90 then return { x = d.x, z = d.z, act = "strike" } end
			end
			return nil
		end,
	}
end
return Parts
