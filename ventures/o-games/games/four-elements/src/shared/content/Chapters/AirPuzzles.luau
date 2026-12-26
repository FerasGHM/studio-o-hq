--!strict
-- Skyhaven's two puzzles: The Still Windmills and The Chime Hall.
local Parts = require("./AirParts")
local WREN = "story.mentor.Air"

---------------------------------------------------------------- 3 The Still Windmills
-- The mountain wind enters at the north end and runs down one lane. At three crossings it can turn off
-- through shutters to a mill, or out through a gap in the wall. It goes through every open shutter it
-- reaches, and a mill winds up its cable only while all the wind reaches it: nothing may leak.
-- Later the wind turns round and comes up the lane from the south, and at last all three cables must be
-- wound at once: a mill without wind slowly lets its cable out again.
type Way = { from: string, shutter: string?, to: string, ribbon: { number } }
local CROSS = { A = -26, B = 6, C = 38 }
local WAYS: { Way } = {
	{ from = "north", to = "A", ribbon = { 0, -41, 6, 30 } },
	{ from = "A", shutter = "a", to = "mill1", ribbon = { -23, -26, 46, 6 } }, { from = "A", shutter = "b", to = "gap", ribbon = { 28, -26, 56, 6 } }, { from = "A", shutter = "c", to = "B", ribbon = { 0, -10, 6, 32 } },
	{ from = "B", shutter = "d", to = "mill2", ribbon = { 23, 6, 46, 6 } }, { from = "B", shutter = "e", to = "gap", ribbon = { -28, 6, 56, 6 } }, { from = "B", shutter = "f", to = "C", ribbon = { 0, 22, 6, 32 } },
	{ from = "C", shutter = "g", to = "mill3", ribbon = { -23, 38, 46, 6 } }, { from = "C", shutter = "h", to = "gap", ribbon = { 28, 38, 56, 6 } },
	{ from = "south", to = "C", ribbon = { 0, 52, 6, 22 } },
}
local SHUTTERS: { [string]: any } = {
	a = { x = -16, z = CROSS.A, side = true }, b = { x = 16, z = CROSS.A, side = true, open = true }, c = { x = 0, z = -10, open = true },
	d = { x = 16, z = CROSS.B, side = true }, e = { x = -16, z = CROSS.B, side = true, open = true }, f = { x = 0, z = 22, open = true },
	g = { x = -16, z = CROSS.C, side = true, time = 18 }, h = { x = 16, z = CROSS.C, side = true, open = true },
}
local MILLS = { { x = -46, z = CROSS.A }, { x = 46, z = CROSS.B }, { x = -46, z = CROSS.C } }
local WIND_UP = 9 -- seconds of full wind a mill needs
local solids: { any }, devices: { any } = {}, {}
for id, s in SHUTTERS do
	table.insert(solids, { id = "panel_" .. id, x = s.x, y = 15, z = s.z, w = if s.side then 1.2 else 11, d = if s.side then 11 else 1.2, h = 8, look = "wood" })
	-- They hang over people's heads; the lever is on the post beside the lane. on = open. The last one has a worn spring: it falls shut by itself.
	table.insert(devices, { id = id, kind = "lever", x = s.x + (if s.side then 0 else 6.5), z = s.z + (if s.side then 6.5 else 0), radius = 1.5, on = s.open == true, toggle = true, closes = "panel_" .. id, time = s.time })
end
table.sort(devices, function(p, q) return p.id < q.id end)
for n, m in MILLS do table.insert(devices, { id = "mill" .. n, kind = "wheel", x = m.x, z = m.z, y = 10, by = "none" }) end
-- The wind itself: pale bands over the lanes it runs through, level with the shutters.
for n, w in WAYS do
	local r = w.ribbon
	table.insert(solids, { id = "wind" .. n, off = true, x = r[1], y = 12, z = r[2], w = r[3], d = r[4], h = 0.4, look = "cloud" })
end

-- Where the wind gets to with the shutters as they are.
local function blows(from: string, open: (string) -> boolean): ({ [string]: boolean }, { [number]: boolean })
	local at, through = { [from] = true } :: { [string]: boolean }, {}
	for _ = 1, 4 do -- the lane has four pieces, and the wind may run along it either way
		for n, w in WAYS do
			if w.from == "north" and from ~= "north" or w.from == "south" and from ~= "south" or w.shutter and not open(w.shutter) then continue end
			if at[w.from] or CROSS[w.to] and at[w.to] then at[w.from], at[w.to], through[n] = true, true, true end
		end
	end
	return at, through
end
local function alone(at: { [string]: boolean }, mill: number): boolean
	if at.gap or not at["mill" .. mill] then return false end
	for n = 1, 3 do if n ~= mill and at["mill" .. n] then return false end end
	return true
end
local function mill(n: number, solution: { [string]: boolean }, order: { string }, from: string): (any, any, any, any)
	local function start(stage: any)
		stage.data.full = 0
		for i = 1, n - 1 do stage:set("mill" .. i, true) end
	end
	local function each(stage: any, dt: number)
		local at, through = blows(from, function(id) return stage:on(id) end)
		for i in WAYS do stage:solid("wind" .. i, through[i] == true) end
		local full = alone(at, n)
		stage:set("mill" .. n, full or stage.data.full >= WIND_UP)
		local before = stage.data.full
		stage.data.full = if full then before + dt else math.max(0, before - dt * 0.5)
		if full and before == 0 then stage:line({ who = WREN, key = "story.Air3.turns" }) end
	end
	local function solved(stage: any): boolean return stage.data.full >= WIND_UP end
	local function solve(stage: any, _me: any): any
		for _, id in order do
			if stage:on(id) ~= (solution[id] == true) then return { x = stage.byId[id].x, z = stage.byId[id].z, act = "strike" } end
		end
		return { x = 0, z = 0, act = "fight" }
	end
	return start, each, solved, solve
end
-- All three at once, with the wind from the south. ENOUGH = what each must hold at the same moment.
local FULL, ENOUGH, SLIP = 10, 4, 0.11
local SOUTH: { { [string]: boolean } } = { { f = true, c = true, a = true }, { f = true, d = true }, { g = true } }
local SHUT_FIRST = { "h", "e", "b", "g", "f", "c", "d", "a" }
local function allThree(more: any): any
	local st: any = { objective = "story.Air3.6", checkpoint = true, hint = "story.Air3.hint6" }
	st.start = function(stage: any)
		stage.data.wound, stage.data.aim = { 0, 0, 0 }, nil
		for i = 1, 3 do stage:set("mill" .. i, false) end
	end
	st.each = function(stage: any, dt: number)
		local wound = stage.data.wound
		local at, through = blows("south", function(id) return stage:on(id) end)
		for i in WAYS do stage:solid("wind" .. i, through[i] == true) end
		for i = 1, 3 do
			local before = wound[i]
			wound[i] = if alone(at, i) then math.min(FULL, before + dt) else math.max(0, before - SLIP * dt)
			stage:set("mill" .. i, wound[i] >= ENOUGH)
			if before >= ENOUGH and wound[i] < ENOUGH then stage:line({ who = WREN, key = "story.Air3.slips" }) end
		end
	end
	st.solved = function(stage: any): boolean
		for i = 1, 3 do if stage.data.wound[i] < ENOUGH then return false end end
		return true
	end
	st.solve = function(stage: any, _me: any): any
		local d = stage.data
		if d.aim and d.wound[d.aim] >= FULL - 0.5 then d.aim = nil end
		if not d.aim then
			d.aim = 1
			for i = 2, 3 do if d.wound[i] < d.wound[d.aim] then d.aim = i end end
		end
		local want = SOUTH[d.aim]
		for _, shut in { true, false } do
			for _, id in SHUT_FIRST do
				if stage:on(id) == shut and (want[id] ~= true) == shut then return { x = stage.byId[id].x, z = stage.byId[id].z, act = "strike" } end
			end
		end
		return { x = 0, z = 0, act = "fight" }
	end
	for k, v in more do st[k] = v end
	return st
end
local EDGE = { { x = 30, z = -46 }, { x = -30, z = -46 }, { x = 46, z = 24 }, { x = -46, z = 22 } }
local function millStep(n: number, solution: { [string]: boolean }, order: { string }, more: any, from: string?): any
	local st: any = { objective = "story.Air3." .. n, checkpoint = true, hint = "story.Air3.hint" .. n, spawns = EDGE }
	st.start, st.each, st.solved, st.solve = mill(n, solution, order, from or "north")
	for k, v in more do st[k] = v end
	return st
end
local windmills = {
	id = "Air3", temple = "Air", index = 3, kind = "puzzle", name = "story.Air3.name", map = "Air/StillWindmills", sky = "day", ground = function(x: number, z: number): string
		local px, pz = (x - 15.5) * 4, (z - 15.5) * 4
		if math.abs(px) < 7 then return "Stone" end
		for _, c in CROSS do if math.abs(pz - c) < 7 then return "Stone" end end
		return "Grass"
	end,
	solids = solids, devices = devices, start = { { x = 0, z = 50 }, { x = 6, z = 50 } }, goal = {}, lines = {}, reward = { essence = 300, items = {} },
	steps = {
		millStep(1, { a = true }, { "c", "b", "a" }, { say = { "story.Air3.a", { who = WREN, key = "story.Air3.b" }, { who = WREN, key = "story.Air3.c" } }, stream = { of = { { kind = "Brawler" } }, alive = 1, every = 14, first = 12 } }),
		{ objective = "story.Air3.guard", checkpoint = true, spawns = EDGE, hint = "story.Air3.hintGuard", waves = { { { kind = "Brawler", count = 2 }, { kind = "Thrower" } }, { { kind = "Dancer", count = 2 } } } },
		millStep(2, { c = true, d = true }, { "a", "b", "c", "e", "f", "d" }, { say = { { who = WREN, key = "story.Air3.d" } }, stream = { of = { { kind = "Dancer" }, { kind = "Thrower" } }, alive = 1, every = 12, first = 8 } }),
		{ objective = "story.Air3.guard", checkpoint = true, spawns = EDGE, hint = "story.Air3.hintGuard", waves = { { { kind = "Warden", count = 1 }, { kind = "Thrower", count = 2 } }, { { kind = "WindDancer", count = 1 }, { kind = "Brawler", count = 1 } } } },
		millStep(3, { c = true, f = true, g = true }, { "a", "b", "c", "d", "e", "f", "h", "g" }, { say = { { who = WREN, key = "story.Air3.e" } }, stream = { of = { { kind = "Brawler" }, { kind = "Dancer" } }, alive = 2, every = 10, first = 8 } }),
		{ objective = "story.Air3.guard", checkpoint = true, spawns = EDGE, hint = "story.Air3.hintGuard", waves = { { { kind = "Hawk", count = 2 }, { kind = "Warden" } }, { { kind = "Dancer" }, { kind = "Thrower" }, { kind = "Hawk" } } } },
		millStep(1, { f = true, c = true, a = true }, { "g", "h", "d", "e", "b", "f", "c", "a" }, { objective = "story.Air3.5", hint = "story.Air3.hint5", say = { "story.Air3.h", { who = WREN, key = "story.Air3.i" } }, stream = { of = { { kind = "Thrower" }, { kind = "Brawler" } }, alive = 1, every = 12, first = 10 } }, "south"),
		allThree({ say = { { who = WREN, key = "story.Air3.j" }, { who = WREN, key = "story.Air3.k" } }, spawns = EDGE, stream = { of = { { kind = "Brawler" }, { kind = "Hawk" } }, alive = 1, every = 16, first = 14 } }),
		{ objective = "story.Air3.4", say = { "story.Air3.f" }, checkpoint = true, reach = { x = 0, y = 0, z = -48, r = 6 }, start = function(stage) for i = 1, 3 do stage:set("mill" .. i, true) end end, after = { { who = WREN, key = "story.Air3.g" } } },
	},
	ways = WAYS, shutters = SHUTTERS, mills = MILLS,
}

---------------------------------------------------------------- 6 The Chime Hall
-- Three rooms, each with a row of chimes. The hall plays a melody once; ring it back. A wrong note wakes
-- a Hushed, and the hall plays again. In the last room one song grows, a note at a time.
local ROOMS = {
	{ z = 38, chimes = 4, songs = { 3, 4 }, wakes = "Brawler" },
	{ z = 0, chimes = 5, songs = { 4, 5 }, wakes = "Dancer" },
	{ z = -38, chimes = 6, songs = { 3, 4, 5, 6 }, grows = true, wakes = "WindDancer" },
}
local HALF, NOTE = 30, 0.85 -- half the width of the hall; seconds between two notes
local hall: { any }, chimes: { any } = {}, {}
for _, s in { -1, 1 } do table.insert(hall, { x = s * (HALF + 2), y = 26, z = 0, w = 4, d = 120, h = 26, look = "marble" }) end
for n, z in { 19, -19 } do
	for _, s in { -1, 1 } do table.insert(hall, { x = s * (HALF / 2 + 3), y = 26, z = z, w = HALF - 6, d = 3, h = 26, look = "marble" }) end
	table.insert(hall, { id = "door" .. n, x = 0, y = 16, z = z, w = 12, d = 2, h = 16, look = "gold" })
end
local function chimeAt(room: number, n: number): (number, number)
	local r = ROOMS[room]
	return (n - (r.chimes + 1) / 2) * 8.5, r.z - 8
end
for room, r in ROOMS do
	for n = 1, r.chimes do
		local x, z = chimeAt(room, n)
		table.insert(chimes, { id = room .. "." .. n, kind = "chime", x = x, z = z, radius = 1.5, time = 0.5 })
	end
end
local function song(stage: any, room: number, length: number, from: { number }?): { number }
	local out: { number } = if from then table.clone(from) else {}
	while #out < length do
		local n = math.floor(stage.rng() * ROOMS[room].chimes) + 1
		if n ~= out[#out] then table.insert(out, n) end
	end
	return out
end
-- For the test player: through the door into a room.
local function inside(room: number, me: any): any
	local wall = ROOMS[room].z + 19
	if math.abs(me.x) > 4 and me.z > wall + 1 then return { x = 0, z = wall + 6, act = "stand", now = true } end
	return { x = 0, z = wall - 7, act = "stand", now = true }
end
local function enter(room: number): any
	return { objective = "story.Air6.enter", reach = { x = 0, y = 0, z = ROOMS[room].z + 12, r = 6 }, solve = function(_stage: any, me: any): any return inside(room, me) end }
end
local function melody(room: number, more: any): any
	local r = ROOMS[room]
	local st: any = { objective = "story.Air6." .. room, checkpoint = true, hint = "story.Air6.hint", at = { { x = 0, z = r.z + 12 }, { x = 5, z = r.z + 12 } }, spawns = { { x = -24, z = r.z + 12 }, { x = 24, z = r.z + 12 } } }
	local function play(stage: any, wait: number)
		local d = stage.data
		d.playing, d.next, d.rung, d.recall = wait, 1, 0, nil
	end
	local function begin(stage: any, n: number)
		stage.data.song, stage.data.nth = song(stage, room, r.songs[n], if r.grows and n > 1 then stage.data.song else nil), n
		play(stage, 2)
	end
	st.start = function(stage: any)
		stage.data.solved, stage.data.recall = false, nil
		for i = 1, room - 1 do stage:solid("door" .. i, false) end
		begin(stage, 1)
	end
	st.each = function(stage: any, dt: number)
		local d = stage.data
		if not d.playing then return end
		d.playing -= dt
		if d.playing > 0 then return end
		if d.next > #d.song then
			d.playing = nil
			stage:say("objective", { key = "story.Air6.ring" })
			return
		end
		stage:set(room .. "." .. d.song[d.next], true)
		d.next += 1
		d.playing = NOTE
	end
	st.used = function(stage: any, device: any)
		local d = stage.data
		if d.playing or d.solved then return end
		if device.id == room .. "." .. d.song[d.rung + 1] then
			d.rung += 1
			if d.rung < #d.song then return end
			if d.nth < #r.songs then
				if d.nth == 1 then stage:line({ who = WREN, key = if r.grows then "story.Air6.grows" else "story.Air6.longer" }) end
				begin(stage, d.nth + 1)
				stage:say("objective", { key = "story.Air6." .. room })
			else d.solved = true end
			return
		end
		stage:say("wrong", {})
		if stage:enemies() < 1 then stage:spawnFoe({ kind = r.wakes }) end
		stage:say("objective", { key = "story.Air6." .. room })
		play(stage, 2.5)
	end
	st.solved = function(stage: any): boolean return stage.data.solved == true end
	-- The test player listens, and now and then remembers a note wrong: more often in a long melody.
	st.solve = function(stage: any, me: any): any
		local d = stage.data
		if d.playing or d.solved then return { x = 0, z = r.z, act = "fight" } end
		local key = d.nth .. "." .. d.rung
		if not d.recall or d.recall.key ~= key then
			local n = d.song[d.rung + 1]
			if stage.rng() < 0.02 * (#d.song - 2) then n = n % r.chimes + 1 end
			d.recall = { key = key, n = n }
		end
		local x, z = chimeAt(room, d.recall.n)
		if me.z > r.z + 17 then return inside(room, me) end
		if math.abs(me.x - x) > 2.5 then return { x = x, z = z + 4, act = "stand" } end
		return { x = x, z = z, act = "strike" }
	end
	st.done = function(stage: any) if room < 3 then stage:solid("door" .. room, false) end end
	for k, v in more do st[k] = v end
	return st
end
local chimeHall = {
	id = "Air6", temple = "Air", index = 6, kind = "puzzle", name = "story.Air6.name", map = "Air/ChimeHall", sky = "dusk", ground = function(_: number, _z: number): string return "Stone" end,
	solids = hall, devices = chimes, start = { { x = 0, z = 50 }, { x = 5, z = 50 } }, goal = {}, lines = {}, reward = { essence = 300, items = {} },
	steps = {
		melody(1, { say = { "story.Air6.a", { who = WREN, key = "story.Air6.b" } } }),
		enter(2),
		{ objective = "story.Air6.guard", checkpoint = true, at = { { x = 0, z = 10 }, { x = 5, z = 10 } }, spawns = { { x = -20, z = -8 }, { x = 20, z = -8 } }, hint = "story.Air6.hintGuard", waves = { { { kind = "Thrower", count = 1 }, { kind = "Brawler", count = 2 } }, { { kind = "Warden", count = 2 } } } },
		melody(2, { say = { { who = WREN, key = "story.Air6.c" } } }),
		enter(3),
		{ objective = "story.Air6.guard", checkpoint = true, at = { { x = 0, z = -26 }, { x = 5, z = -26 } }, spawns = { { x = -20, z = -50 }, { x = 20, z = -50 } }, hint = "story.Air6.hintGuard", waves = { { { kind = "Dancer", count = 2 } }, { { kind = "WindDancer", count = 2 }, { kind = "Thrower" } } } },
		melody(3, { say = { "story.Air6.d" }, after = { { who = WREN, key = "story.Air6.e" }, "story.Air6.f" } }),
	},
	rooms = ROOMS, half = HALF,
}
return { windmills = Parts.settle(windmills), chimeHall = Parts.settle(chimeHall) }
