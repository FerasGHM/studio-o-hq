--!strict
-- Skyhaven's two mid-bosses: The Kite Thief and The Twin Dancers. The Guardian is in AirGuardian.
local Course = require("../../story/Course")
local Parts = require("./AirParts")
local Y, BOTTOM = 40, 18
local WREN = "story.mentor.Air"
local function circle(r: number): any return { kind = "circle", range = 0, radius = r } end

---------------------------------------------------------------- 4 The Kite Thief
-- Phase 1: he hangs from a great kite ahead of the player, over the roofs. Its three lines have caught on
-- posts along the way; a strike cuts one. Phase 2: the kite comes down in a walled yard, and he fights.
local solids: { any } = {}
local function roof(x: number, y: number, z: number, w: number, d: number, look: string): any
	table.insert(solids, { x = x, y = y, z = z, w = w, d = d, h = 5, look = look })
	return { x = x, y = y, z = z }
end
-- Steps from roof to roof, laid backwards from the yard at the middle of the place.
local HOPS: { any } = {
	{ 0, 0, -32, 40, 16, "wood" }, { 6, 1, -20, 14, 12, "roof" }, { 10, 2, -15, 12, 12, "roof" }, { 10, 1, -14, 12, 12, "tile" }, { -2, -1, -17, 12, 14, "roof" }, { -12, 1, -13, 12, 12, "roof" }, { -12, 1, -12, 12, 12, "tile" }, { -4, 1, -22, 26, 24, "tile", 1 },
	{ -10, 0, -23, 14, 12, "roof" }, { -13, 1, -12, 12, 12, "roof" }, { -13, 1, -13, 12, 12, "tile" }, { 0, -2, -18, 12, 14, "roof" }, { 8, -2, -17, 14, 12, "roof" }, { 14, 1, -12, 12, 12, "tile" }, { 14, 1, -11, 12, 12, "roof" }, { 4, 2, -16, 12, 12, "roof" }, { -4, 0, -17, 12, 12, "tile" }, { -4, 0, -22, 26, 24, "tile", 2 },
	{ 10, 1, -22, 12, 12, "roof" }, { 12, 1, -14, 12, 12, "tile" }, { 10, 1, -15, 12, 12, "roof" }, { -2, -2, -17, 12, 12, "roof" }, { -12, -1, -14, 12, 12, "tile" }, { -12, 0, -13, 10, 10, "roof" }, { -8, -1, -15, 12, 12, "roof" }, { 2, -2, -17, 10, 10, "tile" }, { 6, -1, -15, 12, 12, "roof" }, { 2, -1, -20, 26, 20, "roof", 3 },
}
local LINES: { any } = {}
local quay: any
local route: { any } = {}
do
	local x, y, z = 0, 44, 60 -- the last roof before the yard
	for _, h in HOPS do x -= h[1]; y -= h[2]; z -= h[3] end
	quay = roof(x, y, z, 44, 40, "marble")
	table.insert(route, { x = x, y = y, z = z - 10 })
	for _, h in HOPS do
		x += h[1]; y += h[2]; z += h[3]
		table.insert(route, roof(x, y, z, h[4], h[5], h[6]))
		if h[7] then LINES[h[7]] = { id = "line" .. h[7], x = x, y = y, z = z } end
	end
end
table.insert(route, { x = 0, y = Y, z = 38 })
table.insert(route, { x = 0, y = Y, z = 0 })
-- The yard, closed by a low wall with one opening toward the roofs.
table.insert(solids, { x = 0, y = Y, z = 0, w = 76, d = 76, h = 8, look = "stone" })
table.insert(solids, { x = 0, y = Y, z = 42, w = 14, d = 18, h = 5, look = "wood" })
for _, w in { { -39, 0, 3, 81 }, { 39, 0, 3, 81 }, { 0, -39, 81, 3 }, { -23, 39, 32, 3 }, { 23, 39, 32, 3 } } do
	table.insert(solids, { x = w[1], y = Y + 7, z = w[2], w = w[3], d = w[4], h = 9, look = "marble" })
end
local posts: { any } = {}
for _, l in LINES do table.insert(posts, { id = l.id, kind = "post", x = l.x, y = l.y, z = l.z, radius = 1.2 }) end
local function lineAt(n: number): number return Course.along(route, LINES[n].x, LINES[n].y, LINES[n].z) end

local function cut(b: any): number
	local n = 0
	for _, l in LINES do if b.stage:on(l.id) then n += 1 end end
	return n
end
local thief: any = {
	id = "KiteThief", name = "story.boss.KiteThief", element = "Air", health = 440, size = 1.5, walk = 13, near = 7, floor = Y,
	phases = {
		{
			untilHealth = 0.76, closed = 0, rest = 2.4, y = 22, hint = "story.Air4.hint1",
			attacks = {
				-- Pots of soot, thrown at whoever runs below: at the height of the roof they stand on.
				{ id = "Pots", delay = 1.1, y = 22, openY = 22, opening = 0.6, damage = 13, hit = circle(5), knock = { push = 10, lift = 8, stun = 0.4 }, aim = function(b)
					local o = b:living()[1]
					return { { x = o.x, z = o.z, y = b.stage.safe[o.id] and o.y or Y, prey = o.id } }
				end },
			},
			enter = function(b) b.reach = 700 end,
			each = function(b, dt)
				local stage, o = b.stage, b:living()[1]
				if not o then return end
				-- He keeps ahead of the player, as far as the lines let him.
				local s, limit = Course.along(route, o.x, o.y, o.z) + 34, Course.length(route)
				for n, l in LINES do if not stage:on(l.id) then limit = math.min(limit, lineAt(n) + 16); break end end
				local p = Course.point(route, math.min(s, limit))
				local dx, dz = p.x - b.f.x, p.z - b.f.z
				local d = math.sqrt(dx * dx + dz * dz)
				if d > 0.1 then
					local k = math.min(1, 34 * dt / d)
					b.f.x += dx * k; b.f.z += dz * k
				end
				b.f.hp = math.min(b.f.hp, b.f.maxHp * (1 - 0.07 * cut(b)))
				-- All three cut and the player in the yard: down he comes.
				if cut(b) == 3 and o.grounded and math.abs(o.x) < 34 and math.abs(o.z) < 33 and o.y < Y + 2 then b.f.hp = b.f.maxHp * 0.76 end
			end,
		},
		{
			untilHealth = 0, rest = 0.9, closed = 0.7, hint = "story.Air4.hint2",
			enter = function(b)
				b.reach, b.f.x, b.f.z = 32, 0, -12
				for _, p in b.stage.players do b.stage.safe[p.id] = { x = 0, y = Y, z = 26 } end
			end,
			attacks = {
				-- A torn line with a hook: it drags whoever it catches to him.
				{ id = "Hook", delay = 0.8, active = 0.2, opening = 1.8, damage = 10, hit = { kind = "lane", range = 38, width = 2.5 }, knock = { push = -46, lift = 10, stun = 0.5 } },
				-- What is left of the kite as a fan.
				{ id = "Fan", delay = 0.9, active = 0.2, opening = 2.4, damage = 12, hit = { kind = "cone", range = 24, angle = 42 }, knock = { push = 70, lift = 16, stun = 0.6 } },
				-- Up on a gust and down on the mark, twice.
				{ id = "Swoop", aim = "target", follow = 0.5, delay = 1.2, count = 2, travel = "mark", y = 18, opening = 3, damage = 13, hit = circle(8), knock = { push = 40, lift = 26, stun = 0.7 } },
				{ id = "Whirl", delay = 1, active = 1.1, opening = 2.6, damage = 11, jump = true, guard = "no", everyone = true, hit = { kind = "ring", range = 40, width = 2.2 } },
			},
		},
	},
}
local function near(dx: number, dz: number): any return { x = quay.x + dx, y = quay.y, z = quay.z + dz } end
local function spot(n: number, r: number): any return { x = LINES[n].x, y = LINES[n].y, z = LINES[n].z, r = r } end
local kiteThief = {
	id = "Air4", temple = "Air", index = 4, kind = "midboss", name = "story.Air4.name", map = "Air/KiteThief", sky = "evening", bottom = BOTTOM, solids = solids, devices = posts,
	start = { near(0, 8), near(5, 8) }, goal = {}, lines = {}, reward = { essence = 600, items = { "look:KiteTrail" } },
	steps = {
		{ objective = "story.Air4.1", say = { { who = WREN, key = "story.Air4.a" }, { who = "story.boss.KiteThief", key = "story.Air4.b" } }, hint = "story.Air4.hint0", each = Parts.within(quay, 44, 40), waves = {
			{ { kind = "Brawler", count = 2, at = { near(-12, -10), near(12, -10) } }, { kind = "Dancer", at = { near(0, -14) } } },
			{ { kind = "Thrower", count = 2, at = { near(-16, -14), near(16, -14) } }, { kind = "Warden", at = { near(0, -12) } } },
			{ { kind = "Dancer", count = 2, at = { near(-12, -12), near(12, -12) } }, { kind = "Brawler", at = { near(0, -14) } } },
		} },
		{
			objective = "story.Air4.2", say = { { who = WREN, key = "story.Air4.c" } }, boss = thief, route = route,
			spots = { spot(1, 10), spot(2, 10), spot(3, 9), { x = 0, y = Y, z = 26, r = 9 } },
			start = function(stage)
				-- After a loss, the lines behind the player stay cut.
				local s = stage.safe[stage.players[1].id]
				local behind = Course.along(route, s.x, s.y or 0, s.z)
				for n, l in LINES do if stage.phase > 1 or lineAt(n) < behind - 8 then stage:set(l.id, true) end end
			end,
			used = function(stage, d)
				if d.kind == "post" then stage:line({ who = "story.boss.KiteThief", key = "story.Air4." .. d.id }) end
			end,
			solve = function(stage, me)
				if not stage.boss or stage.boss.phase > 1 then return nil end
				for _, l in LINES do
					if not stage:on(l.id) and math.abs(me.y - l.y) < 2 and math.abs(me.x - l.x) < 13 and math.abs(me.z - l.z) < 9.5 then return { x = l.x, z = l.z, act = "strike", now = true } end
				end
				return nil
			end,
			after = { { who = "story.boss.KiteThief", key = "story.Air4.d" }, { who = WREN, key = "story.Air4.e" } },
		},
	},
	quay = quay, route = route, lines3 = LINES,
}

---------------------------------------------------------------- 8 The Twin Dancers
-- Aeli and Oela. Close together they heal each other. One that is beaten kneels for ten seconds; if the
-- other is not beaten by then, she stands up again. In the second half they trade places in a gust.
-- They are ordinary fighters, so every push, launch and throw moves them: that is how they are parted.
local KNEEL, CLOSE = 10, 15
local TWINS = {
	{ name = "story.boss.Aeli", body = "TwinAeli", at = { x = -14, z = -16 }, attack = { id = "GaleStep", hit = { kind = "lane", range = 28, width = 3 }, delay = 0.7, active = 0.22, opening = 1.3, damage = 15, travel = "lane", element = "Air" } },
	{ name = "story.boss.Oela", body = "TwinOela", at = { x = 14, z = -16 }, attack = { id = "Ribbon", hit = { kind = "circle", range = 0, radius = 11 }, delay = 0.75, opening = 1.5, damage = 15, element = "Air", knock = { push = 48, lift = 14, stun = 0.5 } } },
}
local Pattern = require("../../story/Pattern")
local function kneeling(e: any): boolean return (e.kneel or 0) > 0 end
local GUST: any = { id = "TradePlaces", hit = circle(6), delay = 1.1, opening = 0, damage = 12, element = "Air", knock = { push = 36, lift = 20, stun = 0.5 } }
local function twins(stage: any): { any } return stage.data.twins end
local function spawn(stage: any)
	stage.data.twins, stage.data.trade, stage.data.both = {}, 8, false
	for n, t in TWINS do
		local e = stage:spawnFoe({ kind = "WindDancer", level = 1, name = t.name, body = t.body, hp = 100 }, t.at)
		local f = e.f
		f.kin = "Twin" -- their healing is their own, below
		local a: any = table.clone(t.attack)
		local reach = if a.hit.kind == "lane" then a.hit.range - 4 else a.hit.radius + 1
		a.when = function(b: any): boolean
			for _, o in b:living() do if (o.x - f.x) ^ 2 + (o.z - f.z) ^ 2 < reach ^ 2 then return e:mayAttack() end end
			return false
		end
		e.pattern = Pattern.new(stage.fight, f, { id = t.body, name = t.name, element = "Air", health = f.maxHp, phases = { { untilHealth = 0, rest = 3.2, attacks = { a } } } }, { rng = stage.rng, light = true })
		e.pattern.data.foe = e
		if stage.data.half then f.hp = f.maxHp * 0.5 end
		stage.data.twins[n] = e
		stage:say("bossbar", { id = f.id, name = t.name, body = t.body, phases = 2, phase = if stage.data.half then 2 else 1 })
	end
end
local function dance(stage: any, dt: number)
	local d = stage.data
	local a, b = twins(stage)[1], twins(stage)[2]
	if d.both then return end
	local gap = math.sqrt((a.f.x - b.f.x) ^ 2 + (a.f.z - b.f.z) ^ 2)
	local healing = gap < CLOSE and not kneeling(a) and not kneeling(b) and (a.f.hp < a.f.maxHp or b.f.hp < b.f.maxHp)
	if healing ~= d.healing then d.healing = healing; stage:say("twins", { healing = healing, a = a.f.id, b = b.f.id }) end
	for _, e in { a, b } do
		local f = e.f
		if healing then f.hp = math.min(f.maxHp * (if d.half then 0.6 else 1), f.hp + f.maxHp * 0.01 * dt) end
		if kneeling(e) then
			e.kneel -= dt
			e.gone = 0 -- she stays where she fell
			if e.kneel <= 0 then
				stage.fight:respawn(f.id, f.x, f.z, f.maxHp * 0.25)
				stage:say("pose", { id = f.id, mode = "rest" })
				stage:line({ who = if e == a then TWINS[1].name else TWINS[2].name, key = "story.Air8.up" })
			end
		elseif f.state == "dead" then
			e.kneel, e.gone = KNEEL, 0
			stage:say("pose", { id = f.id, mode = "open", time = KNEEL })
			local other = if e == a then b else a
			if kneeling(other) then d.both = true else stage:line("story.Air8.kneel") end
		end
	end
	if not d.half and math.min(a.f.hp / a.f.maxHp, b.f.hp / b.f.maxHp) < 0.5 then
		d.half = true
		stage:line({ who = TWINS[1].name, key = "story.Air8.trade" })
		for _, e in { a, b } do stage:say("bossbar", { id = e.f.id, name = TWINS[if e == a then 1 else 2].name, body = TWINS[if e == a then 1 else 2].body, phases = 2, phase = 2 }) end
	end
	if not d.half or kneeling(a) or kneeling(b) then return end
	d.trade -= dt
	if d.trade > 0 then return end
	d.trade = 12
	local gust = table.clone(GUST)
	gust.on = { land = function(_, m: any)
		if m.at.fx ~= 1 or kneeling(a) or kneeling(b) or a.f.state == "held" or b.f.state == "held" then return end
		local ax, az, bx, bz = a.f.x, a.f.z, b.f.x, b.f.z
		stage.world.place(a.f.id, bx, 0, bz)
		stage.world.place(b.f.id, ax, 0, az)
		stage:say("twins", { traded = true, a = a.f.id, b = b.f.id })
	end }
	stage.nature:put(gust, { { x = a.f.x, z = a.f.z, fx = 1, fz = 0 }, { x = b.f.x, z = b.f.z, fx = 0, fz = 1 } })
end
local YARD = { { x = 0, z = 24 }, { x = 6, z = 24 } }
local twinDancers = {
	id = "Air8", temple = "Air", index = 8, kind = "midboss", name = "story.Air8.name", map = "Air/TwinDancers", sky = "dusk", ground = function(x: number, z: number): string
		local d = math.sqrt((x - 15.5) ^ 2 + (z - 15.5) ^ 2)
		return if d < 5 or (d > 9 and d < 10.2) or d > 13 then "Stone" else "Grass"
	end,
	start = YARD, goal = {}, lines = {}, reward = { essence = 600, items = { "look:TwinSpin" } },
	steps = {
		{ objective = "story.Air8.1", say = { "story.Air8.a" }, at = YARD, spawns = { { x = -30, z = -30 }, { x = 30, z = -30 }, { x = 0, z = -40 } }, hint = "story.Air8.hint1", waves = {
			{ { kind = "WindDancer", count = 2 } },
			{ { kind = "WindDancer", count = 1 }, { kind = "Thrower", count = 2 } },
		}, after = { { who = WREN, key = "story.Air8.b" } } },
		{
			objective = "story.Air8.2", say = { { who = "story.boss.Aeli", key = "story.Air8.c" }, { who = "story.boss.Oela", key = "story.Air8.d" } }, checkpoint = true, at = YARD, hint = "story.Air8.hint2",
			start = spawn, each = dance, solved = function(stage) return stage.data.both == true end,
			-- The test player wears both down evenly, as the hint says.
			solve = function(stage, me)
				local a, b = twins(stage)[1], twins(stage)[2]
				local e = if kneeling(a) then b elseif kneeling(b) then a elseif a.f.hp > b.f.hp + 6 then a elseif b.f.hp > a.f.hp + 6 then b else nil
				if not e then return nil end
				local other = if e == a then b else a
				local d, d2 = (e.f.x - me.x) ^ 2 + (e.f.z - me.z) ^ 2, (other.f.x - me.x) ^ 2 + (other.f.z - me.z) ^ 2
				return if d > 7 ^ 2 and d2 < d then { x = e.f.x, z = e.f.z, act = "stand", now = true } else nil
			end,
			after = { { who = "story.boss.Oela", key = "story.Air8.e" }, { who = "story.boss.Aeli", key = "story.Air8.f" }, "story.Air8.g" },
		},
	},
}
return { kiteThief = Parts.settle(kiteThief), twinDancers = Parts.settle(twinDancers) }
