--!strict
-- Skyhaven's two runs: Leap of Faith and The Glider.
local Parts = require("./AirParts")
local Y, BOTTOM = 40, 18
local WREN = "story.mentor.Air"

---------------------------------------------------------------- 1 Leap of Faith
-- Six crossings, each with something new, and a large island with Hushed after the first four.
local solids: { any } = {}
local function island(p: any, w: number, d: number, look: string?): any
	table.insert(solids, { x = p.x, y = p.y, z = p.z, w = w, d = d, h = 6, look = look or "grass" })
	return p
end
local gate = island({ x = 0, y = Y, z = 0 }, 30, 26, "marble")
-- Calm air: long, level steps, then a climb.
local one = Parts.way(gate, {
	{ 0, 0, -20, 10, 10 }, { 4, 0, -16, 10, 10 }, { -8, 1, -15, 9, 9 }, { -6, 2, -14, 9, 9 }, { 8, 2, -14, 9, 9, { look = "marble" } },
	{ 12, 1, -10, 9, 9 }, { 2, 2, -15, 9, 9 }, { -10, 1, -12, 9, 9 }, { -8, 0, -14, 10, 10, { look = "marble" } },
	{ 0, 2, -15, 9, 9 }, { 10, 1, -12, 9, 9 }, { 13, 0, -9, 9, 9 }, { 6, 2, -14, 9, 9, { look = "marble" } }, { -4, 2, -14, 8, 8 }, { -10, 0, -12, 8, 8 }, { -4, 1, -15, 10, 10, { look = "marble" } },
}, solids)
local a = Parts.last(one)
local isleA = island({ x = a.x, y = a.y, z = a.z - 27 }, 38, 36)
-- Gusts from the side, and the first platforms that drift.
local two = Parts.way({ x = isleA.x, y = isleA.y, z = isleA.z - 12 }, {
	{ 0, 0, -16, 38, 8 }, { 0, 1, -17, 11, 11 }, { 0, 0, -16, 10, 10, { move = { x = 10, time = 7 } } }, { 0, 1, -17, 11, 11, { look = "marble" } },
	{ 13, 1, -10, 10, 10 }, { 14, 0, -8, 10, 10 }, { 4, 0, -16, 10, 10, { move = { x = 10, time = 6 } } }, { 0, 2, -16, 11, 11, { look = "marble" } },
	{ -13, 0, -10, 10, 10 }, { -6, 1, -15, 10, 10, { move = { y = 5, time = 5 } } }, { 0, 1, -16, 11, 11, { look = "marble" } },
	{ 6, 0, -15, 9, 9 }, { 8, 1, -13, 9, 9, { move = { x = -9, time = 6 } } }, { 0, 2, -15, 9, 9 }, { -10, 0, -12, 11, 11, { look = "marble" } }, { -13, 0, -9, 9, 9, { move = { z = 5, time = 5 } } }, { -6, 2, -15, 9, 9 }, { 0, 1, -16, 11, 11, { look = "marble" } },
}, solids)
local b = Parts.last(two)
local isleB = island({ x = b.x, y = b.y, z = b.z - 27 }, 40, 36)
-- The old stair: it crumbles under each step.
local three = Parts.way({ x = isleB.x, y = isleB.y, z = isleB.z - 12 }, {
	{ 0, 0, -16, 40, 8, { crumble = 1.4, look = "stone" } }, { 5, 2, -14, 9, 9, { crumble = 1.4, look = "stone" } }, { 9, 2, -11, 9, 9, { crumble = 1.4, look = "stone" } }, { 3, 2, -14, 12, 12, { look = "marble" } },
	{ -9, 2, -12, 8, 8, { crumble = 1.2, look = "stone" } }, { -11, 1, -10, 8, 8, { crumble = 1.2, look = "stone" } }, { -6, 2, -13, 8, 8, { crumble = 1.2, look = "stone" } }, { 0, 1, -15, 12, 12, { look = "marble" } },
	{ 8, 2, -12, 8, 8, { crumble = 1.1, look = "stone" } }, { 10, 2, -10, 8, 8, { crumble = 1.1, look = "stone" } }, { 0, 2, -15, 8, 8, { crumble = 1.1, look = "stone" } }, { -8, 1, -13, 12, 12, { look = "marble" } },
	{ -12, 2, -10, 8, 8, { crumble = 1.1, look = "stone" } }, { -4, 2, -14, 8, 8, { crumble = 1.1, look = "stone" } }, { 6, 2, -13, 8, 8, { crumble = 1, look = "stone" } }, { 12, 1, -9, 8, 8, { crumble = 1, look = "stone" } }, { 2, 2, -15, 12, 12, { look = "marble" } },
	{ 0, 2, -15, 7, 7, { crumble = 1, look = "stone" } }, { -9, 2, -11, 7, 7, { crumble = 1, look = "stone" } }, { -3, 2, -13, 7, 7, { crumble = 1, look = "stone" } }, { 2, 1, -15, 12, 12, { look = "marble" } },
}, solids)
local c = Parts.last(three)
local isleC = island({ x = c.x, y = c.y, z = c.z - 29 }, 42, 38)
-- All of it together.
local four = Parts.way({ x = isleC.x, y = isleC.y, z = isleC.z - 13 }, {
	{ 0, 0, -16, 42, 8 }, { 0, 1, -16, 10, 10, { move = { x = -10, time = 6 } } }, { -4, 1, -16, 10, 10, { crumble = 1.6, look = "stone" } }, { 6, 2, -14, 12, 12, { look = "marble" } },
	{ 14, 1, -8, 10, 10, { move = { z = 6, time = 5 } } }, { 14, 1, -8, 10, 10, { crumble = 1.6, look = "stone" } }, { 2, 2, -15, 10, 10, { move = { y = 6, time = 5 } } }, { 0, 1, -16, 12, 12, { look = "marble" } },
	{ -12, 1, -11, 9, 9, { crumble = 1.4, look = "stone" } }, { -12, 1, -10, 10, 10, { move = { x = 8, time = 6 } } }, { -4, 2, -15, 9, 9, { crumble = 1.4, look = "stone" } }, { 0, 1, -16, 10, 10, { move = { x = 10, time = 5 } } }, { 0, 1, -16, 12, 12, { look = "marble" } },
	{ 10, 2, -12, 9, 9, { crumble = 1.4, look = "stone" } }, { 12, 0, -10, 10, 10, { move = { y = 6, time = 5 } } }, { 2, 2, -15, 9, 9, { crumble = 1.4, look = "stone" } }, { -8, 1, -13, 10, 10, { move = { x = -8, time = 5 } } }, { -4, 1, -15, 12, 12, { look = "marble" } },
}, solids)
local d = Parts.last(four)
local isleD = island({ x = d.x, y = d.y, z = d.z - 29 }, 42, 38)
-- The hanging gardens: rocks that rise and sink like breath. Wait on the low one, ride it up, jump at the top.
local function rise(up: number, time: number): any return { move = { y = up, time = time } } end
local five = Parts.way({ x = isleD.x, y = isleD.y, z = isleD.z - 13 }, {
	{ 0, 0, -16, 42, 8 }, { 0, 5, -16, 11, 11, rise(12, 8) }, { 0, 6, -16, 13, 13, { look = "marble" } },
	{ 13, 5, -9, 11, 11, rise(12, 7) }, { 6, 6, -16, 11, 11 }, { -8, 5, -14, 11, 11, rise(12, 7) }, { -6, 6, -15, 13, 13, { look = "marble" } },
	-- Two in a row, rising in turn: from one straight to the next.
	{ -13, 5, -9, 11, 11, rise(12, 8) }, { -13, 3, -9, 11, 11, { move = { y = 12, time = 8, at = 0.5 } } }, { 0, 6, -16, 13, 13, { look = "marble" } },
	{ 8, 0, -14, 11, 11, { move = { x = 12, time = 7 } } }, { 14, 5, -8, 11, 11, rise(12, 7) }, { 2, 6, -16, 11, 11 }, { -4, 5, -16, 11, 11, { move = { x = -8, y = 11, time = 8 } } }, { -4, 6, -16, 13, 13, { look = "marble" } },
}, solids)
local e = Parts.last(five)
local isleE = island({ x = e.x, y = e.y, z = e.z - 23 }, 36, 24)
-- The hawks' road: broad stones, but a shadow falls on whoever stands still.
local six = Parts.way({ x = isleE.x, y = isleE.y, z = isleE.z - 6 }, {
	{ 0, 0, -16, 36, 8 }, { 0, 0, -18, 14, 14 }, { 12, 1, -14, 14, 14 }, { 10, 1, -15, 14, 14 }, { -2, 1, -19, 16, 16, { look = "marble" } },
	{ -14, 0, -12, 13, 13 }, { -13, 1, -13, 13, 13 }, { 0, 1, -18, 13, 13, { move = { x = 10, time = 7 } } }, { 0, 1, -18, 16, 16, { look = "marble" } },
	{ 13, 2, -12, 12, 12 }, { 4, 2, -17, 12, 12, { crumble = 2, look = "stone" } }, { -10, 2, -14, 12, 12, { crumble = 2, look = "stone" } }, { -10, 1, -15, 16, 16, { look = "marble" } },
	{ 0, 2, -18, 12, 12 }, { 12, 1, -13, 12, 12, { move = { y = 7, time = 6 } } }, { 4, 2, -17, 12, 12, { crumble = 2, look = "stone" } }, { -6, 2, -17, 14, 14, { look = "marble" } },
}, solids)
local g = Parts.last(six)
local door = island({ x = g.x, y = g.y, z = g.z - 22 }, 40, 26, "marble")
-- A Gale Hawk's dive on the stone a player stands on, as in a boss's phase.
local DIVES: any = { untilHealth = 0, rest = 1.6, attacks = { { id = "Dive", delay = 1.3, opening = 0, damage = 14, element = "Air", hit = { kind = "circle", range = 0, radius = 5 }, knock = { push = 14, lift = 8, stun = 0.3 }, aim = function(b: any): any
	local out = {}
	for _, o in b:living() do if o.grounded then table.insert(out, { x = o.x, z = o.z, y = o.y }) end end
	return out
end } } }

local function on(p: any, dx: number, dz: number): any return { x = p.x + dx, y = p.y, z = p.z + dz } end
local function goal(p: any, dz: number): any return { x = p.x, y = p.y, z = p.z + dz, r = 7 } end
local function joined(route: { any }, p: any): { any }
	local out = table.clone(route)
	table.insert(out, p)
	return out
end

-- The test player leaves an island from its middle: from the side the first stone is out of reach.
local function middle(p: any): any
	return function(_stage: any, me: any): any
		if math.abs(me.y - p.y) < 1.5 and math.abs(me.z - p.z) < 36 and math.abs(me.x - p.x) > 5 and me.grounded then return { x = p.x, z = me.z, act = "stand", now = true } end
		return nil
	end
end
local leap = {
	id = "Air1", temple = "Air", index = 1, kind = "run", name = "story.Air1.name", map = "Air/LeapOfFaith", sky = "day", bottom = BOTTOM, solids = solids,
	start = { on(gate, 0, 6), on(gate, 6, 6) }, goal = {}, lines = {}, reward = { essence = 300, items = {} },
	steps = {
		{
			objective = "story.Air1.1", say = { "story.Air1.a", { who = WREN, key = "story.Air1.b" } },
			route = joined(one, on(isleA, 0, 10)), reach = goal(isleA, 10), spots = { Parts.spot(one, 6), Parts.spot(one, 10), Parts.spot(one, 14), Parts.spot(one, 17), { x = isleA.x, y = isleA.y, z = isleA.z + 10, r = 8 } },
		},
		{ objective = "story.Air1.2", checkpoint = true, at = { on(isleA, 0, 10), on(isleA, 6, 10) }, each = Parts.within(isleA, 38, 36), hint = "story.Air1.hint1", waves = {
			{ { kind = "Brawler", count = 2, at = { on(isleA, -9, -10), on(isleA, 9, -10) } } },
			{ { kind = "Brawler", count = 2, at = { on(isleA, -12, 0), on(isleA, 12, 0) } }, { kind = "Thrower", at = { on(isleA, 0, -13) } } },
			{ { kind = "Dancer", at = { on(isleA, 0, -8) } }, { kind = "Brawler", at = { on(isleA, 12, -8) } } },
		} },
		{
			objective = "story.Air1.3", say = { { who = WREN, key = "story.Air1.c" } }, checkpoint = true, at = { on(isleA, 0, 0), on(isleA, 6, 0) }, wind = Parts.gusts(7, 6, { 90, -90 }), hint = "story.Air1.hint2",
			solve = middle(isleA), route = joined(two, on(isleB, 0, 10)), reach = goal(isleB, 10), spots = { Parts.spot(two, 5), Parts.spot(two, 9), Parts.spot(two, 12), Parts.spot(two, 16), Parts.spot(two, 19), { x = isleB.x, y = isleB.y, z = isleB.z + 10, r = 8 } },
		},
		{ objective = "story.Air1.2", checkpoint = true, at = { on(isleB, 0, 10), on(isleB, 6, 10) }, each = Parts.within(isleB, 40, 36), wind = Parts.gusts(6, 6, { 90, -90 }), hint = "story.Air1.hint1", waves = {
			{ { kind = "Dancer", at = { on(isleB, 0, -10) } }, { kind = "Brawler", at = { on(isleB, 12, -4) } } },
			{ { kind = "Warden", at = { on(isleB, 0, -12) } }, { kind = "Thrower", count = 2, at = { on(isleB, -15, -12), on(isleB, 15, -12) } } },
		} },
		{
			objective = "story.Air1.4", say = { "story.Air1.d" }, checkpoint = true, at = { on(isleB, 0, 0), on(isleB, 6, 0) }, hint = "story.Air1.hint3",
			route = joined(three, on(isleC, 0, 10)), reach = goal(isleC, 10), spots = { Parts.spot(three, 5), Parts.spot(three, 9), Parts.spot(three, 13), Parts.spot(three, 18), Parts.spot(three, 22), { x = isleC.x, y = isleC.y, z = isleC.z + 10, r = 8 } },
		},
		{ objective = "story.Air1.5", say = { { who = WREN, key = "story.Air1.e" } }, checkpoint = true, at = { on(isleC, 0, 10), on(isleC, 6, 10) }, each = Parts.within(isleC, 42, 38), hint = "story.Air1.hint4", waves = {
			{ { kind = "Hawk", at = { on(isleC, 0, -10) } } },
			{ { kind = "Hawk", count = 2, at = { on(isleC, -10, -10), on(isleC, 10, -10) } }, { kind = "Brawler", at = { on(isleC, 0, -12) } } },
		} },
		{
			objective = "story.Air1.7", checkpoint = true, at = { on(isleC, 0, 0), on(isleC, 6, 0) }, wind = Parts.gusts(8, 6, { 90, -90, 0 }), hint = "story.Air1.hint2",
			solve = middle(isleC), route = joined(four, on(isleD, 0, 10)), reach = goal(isleD, 10), spots = { Parts.spot(four, 5), Parts.spot(four, 9), Parts.spot(four, 14), Parts.spot(four, 19), { x = isleD.x, y = isleD.y, z = isleD.z + 10, r = 8 } },
		},
		{ objective = "story.Air1.2", checkpoint = true, at = { on(isleD, 0, 10), on(isleD, 6, 10) }, each = Parts.within(isleD, 42, 38), hint = "story.Air1.hint1", waves = {
			{ { kind = "Warden", at = { on(isleD, 0, -8) } }, { kind = "Hawk", count = 2, at = { on(isleD, -14, -12), on(isleD, 14, -12) } } },
			{ { kind = "Dancer", count = 2, at = { on(isleD, -12, -10), on(isleD, 12, -10) } }, { kind = "Thrower", at = { on(isleD, 0, -15) } } },
		} },
		{
			objective = "story.Air1.8", say = { { who = WREN, key = "story.Air1.g" } }, checkpoint = true, at = { on(isleD, 0, 0), on(isleD, 6, 0) }, hint = "story.Air1.hint5",
			solve = middle(isleD), route = joined(five, on(isleE, 0, 4)), reach = goal(isleE, 4), spots = { Parts.spot(five, 4), Parts.spot(five, 8), Parts.spot(five, 11), Parts.spot(five, 16), { x = isleE.x, y = isleE.y, z = isleE.z + 4, r = 8 } },
		},
		{
			objective = "story.Air1.6", say = { "story.Air1.h" }, checkpoint = true, at = { on(isleE, 0, 0), on(isleE, 6, 0) }, hazards = DIVES, hint = "story.Air1.hint6",
			solve = middle(isleE), route = joined(six, on(door, 0, 4)), reach = goal(door, 4), spots = { Parts.spot(six, 6), Parts.spot(six, 10), Parts.spot(six, 14), Parts.spot(six, 18) },
			after = { { who = WREN, key = "story.Air1.f" } },
		},
	},
	places = { gate = gate, isles = { isleA, isleB, isleC, isleD, isleE }, door = door },
}

---------------------------------------------------------------- 7 The Glider
-- Four flights on one of Wren's kites, with a landing between them. The rings hang where the air is
-- clean; the hawks come down beside them, so whoever flies through the rings is rarely struck.
local SPEED = 30
-- Lays a flight from one island to the next: turns = { { length, sideways, down } }.
local function flight(from: any, turns: { { number } }): { any }
	local route: { any } = { { x = from.x, y = from.y, z = from.z } }
	local x, y, z = from.x, from.y, from.z
	for _, t in turns do
		x += t[2]; y -= t[3]; z -= t[1]
		table.insert(route, { x = x, y = y, z = z })
	end
	return route
end
-- every = seconds between two things in the air. The line of rings swings from side to side; `tight` is
-- how much of the width the hawks leave free around it.
local function air(length: number, every: number, half: number, tight: number, seed: number, rocks: boolean): { any }
	local list, n, s = {}, 0, SPEED * 2
	while s < length - SPEED * 1.5 do
		n += 1
		local side = math.sin(n * 0.9 + seed) * (half - 4)
		local up = math.cos(n * 0.7 + seed) * 4
		if n % 2 == 1 then table.insert(list, { s = s, kind = "ring", from = side, y = up, radius = 5 })
		else
			-- A dive takes the wider half of the sky, beside the line from the last ring to the next one.
			local kind = if rocks and n % 6 == 0 then "rock" else "hawk"
			if side > 0 then table.insert(list, { s = s, kind = kind, from = -half, to = side - tight }) else table.insert(list, { s = s, kind = kind, from = side + tight, to = half }) end
		end
		s += SPEED * every
	end
	return list
end
local Course = require("../../story/Course")
local flown: { any } = {}
local function land(p: any, w: number, d: number, look: string?): any
	table.insert(flown, { x = p.x, y = p.y, z = p.z, w = w, d = d, h = 6, look = look or "grass" })
	return p
end
local HALF = 12
local function leg(from: any, turns: { { number } }, every: number, tight: number, seed: number, rocks: boolean, more: any): (any, any)
	local route = flight(on(from, 0, -16), turns)
	local st: any = { objective = "story.Air7.fly", checkpoint = true, at = { from, on(from, 5, 0) }, route = route, hint = "story.Air7.hint", ride = { look = "Kite", speed = SPEED, half = HALF, up = 6, damage = 15, obstacles = air(Course.length(route), every, HALF, tight, seed, rocks) } }
	for k, v in more do st[k] = v end
	return st, Parts.last(route)
end
local home = land({ x = 0, y = 420, z = 0 }, 34, 30, "marble")
local leg1, end1 = leg(home, { { 180, 30, 10 }, { 200, -60, 14 }, { 220, 70, 12 }, { 200, -20, 10 }, { 200, 40, 8 }, { 220, -80, 10 }, { 240, 50, 8 }, { 220, 30, 8 }, { 180, 0, 6 } }, 1.5, 6, 0, false, { say = { { who = WREN, key = "story.Air7.a" }, { who = WREN, key = "story.Air7.b" } } })
local rest1 = land(on(end1, 0, -10), 40, 40)
local leg2, end2 = leg(rest1, { { 160, -60, 12 }, { 180, -80, 14 }, { 200, 90, 12 }, { 180, 80, 10 }, { 200, -40, 12 }, { 180, -60, 10 }, { 200, 90, 12 }, { 220, -30, 8 }, { 200, -80, 10 }, { 160, 20, 6 } }, 1.35, 5, 2, false, { say = { { who = WREN, key = "story.Air7.c" } } })
local rest2 = land(on(end2, 0, -10), 42, 42)
local leg3, end3 = leg(rest2, { { 180, 50, 8 }, { 160, 90, 14 }, { 180, -100, 16 }, { 200, -80, 12 }, { 160, 80, 12 }, { 200, 90, 10 }, { 200, -30, 8 }, { 180, -100, 10 }, { 200, 60, 10 }, { 180, 90, 8 }, { 160, 0, 6 } }, 1.25, 4.5, 4, true, { say = { "story.Air7.d" } })
local rest3 = land(on(end3, 0, -10), 44, 44)
local function skirmish(p: any, w: number, waves: any, line: any): any
	return { objective = "story.Air7.land", landing = true, say = line, checkpoint = true, at = { on(p, 0, 12), on(p, 5, 12) }, hint = "story.Air7.hint2", each = Parts.within(p, w, w), waves = waves }
end
local glider = {
	id = "Air7", temple = "Air", index = 7, kind = "run", name = "story.Air7.name", map = "Air/Glider", sky = "day", bottom = 20, solids = flown,
	start = { home, on(home, 5, 0) }, goal = {}, lines = {}, reward = { essence = 300, items = {} },
	steps = {
		leg1,
		skirmish(rest1, 40, { { { kind = "Hawk", count = 2, at = { on(rest1, -10, -8), on(rest1, 10, -8) } } }, { { kind = "Hawk", count = 2, at = { on(rest1, -12, 0), on(rest1, 12, 0) } }, { kind = "Thrower", at = { on(rest1, 0, -14) } } } }, nil),
		leg2,
		skirmish(rest2, 42, { { { kind = "Brawler", count = 2, at = { on(rest2, -10, -10), on(rest2, 10, -10) } }, { kind = "Hawk", at = { on(rest2, 0, -12) } } }, { { kind = "Warden", at = { on(rest2, 0, -14) } }, { kind = "Hawk", count = 2, at = { on(rest2, -12, -4), on(rest2, 12, -4) } } } }, { "story.Air7.e" }),
		leg3,
		{ objective = "story.Air7.end", landing = true, at = { on(rest3, 0, 14), on(rest3, 5, 14) }, quiet = 4, reach = { x = rest3.x, y = rest3.y, z = rest3.z, r = 9 }, after = { { who = WREN, key = "story.Air7.f" } } },
	},
	isles = { home, rest1, rest2, rest3 },
}
return { leap = Parts.settle(leap), glider = Parts.settle(glider) }
