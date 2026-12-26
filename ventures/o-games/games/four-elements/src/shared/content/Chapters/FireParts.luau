--!strict
-- What Emberhold's chapters are built from: courses laid slab by slab, the room of the bellows, and the
-- three large enemies. Owner: the Fire temple's agent (stream 9). Source: plan/story.md.
local Pattern = require("../../story/Pattern")
local Parts = {}

---------------------------------------------------------------- Courses
-- Lays a run slab by slab, so its solids, route and safe spots always agree. North is -z.
-- slab(length, width, opts): opts.gap = jump before it, rail = low side walls, up = higher than the last, side = shifted to the
-- right; safe = a safe spot; anything else is a field of the solid (look, crumble, move, id, h).
local WAY = { north = { 0, -1 }, east = { 1, 0 }, south = { 0, 1 }, west = { -1, 0 } } :: { [string]: { number } }
local Trail = {}
Trail.__index = Trail
function Parts.trail(x: number, y: number, z: number, way: string): any
	return setmetatable({ x = x, y = y, z = z, way = WAY[way], solids = {} :: { any }, route = {} :: { any }, spots = {} :: { any }, last = nil :: any }, Trail)
end
local function point(self: any, x: number, z: number) table.insert(self.route, { x = x, y = self.y, z = z }) end
function Trail.slab(self: any, long: number, wide: number, opts: any?): any
	local o: any = table.clone(opts or {})
	local hx, hz = self.way[1], self.way[2]
	local gap, side = o.gap or 0, o.side or 0
	self.y += o.up or 0
	self.x += hx * gap - hz * side
	self.z += hz * gap + hx * side
	local cx, cz = self.x + hx * long / 2, self.z + hz * long / 2
	local s = { x = cx, y = self.y, z = cz, w = if hx ~= 0 then long else wide, d = if hx ~= 0 then wide else long, h = o.h or 3, look = o.look or "basalt", crumble = o.crumble, move = o.move, id = o.id, off = o.off }
	table.insert(self.solids, s)
	if o.rail then -- low walls on both sides
		for _, e in { -1, 1 } do table.insert(self.solids, { x = cx - hz * e * (wide / 2 - 0.6), y = self.y + 3, z = cz + hx * e * (wide / 2 - 0.6), w = if hx ~= 0 then long else 1.2, d = if hx ~= 0 then 1.2 else long, h = 3, look = o.look or "basalt" }) end
	end
	if long > 9 then point(self, cx - hx * (long / 2 - 2), cz - hz * (long / 2 - 2)); point(self, cx + hx * (long / 2 - 2), cz + hz * (long / 2 - 2)) else point(self, cx, cz) end
	if o.safe then table.insert(self.spots, { x = cx, y = self.y, z = cz, r = math.max(5, math.min(long, wide) / 2) }) end
	self.x, self.z, self.last = cx + hx * long / 2, cz + hz * long / 2, s
	return self
end
-- Goes on in another direction from the middle of the last slab.
function Trail.turn(self: any, way: string): any
	local s = self.last
	self.route[#self.route] = { x = s.x, y = self.y, z = s.z }
	self.way = WAY[way]
	self.x, self.z = s.x + self.way[1] * s.w / 2, s.z + self.way[2] * s.d / 2
	return self
end
-- An updraft from here straight up to a slab `rise` higher; the next slab is laid from its top.
function Trail.lift(self: any, rise: number): any
	local s = self.last
	point(self, s.x, s.z)
	self.y += rise
	point(self, s.x, s.z)
	return { x = s.x, z = s.z, r = 4, from = self.y - rise, to = self.y + 3, speed = 26 }
end
-- Ends a stretch in the middle of its last slab: its route and safe spots. The next one starts where this one ends.
function Trail.cut(self: any): ({ any }, { any })
	local route, spots = self.route, self.spots
	route[#route] = { x = self.last.x, y = self.y, z = self.last.z } -- the middle, where everyone can wait
	self.route, self.spots = { route[#route] }, {}
	return route, spots
end

---------------------------------------------------------------- The arena
-- Water over a round patch of floor.
function Parts.wet(stage: any, x: number, z: number, radius: number) stage.fight.arena:apply("Water", x, z, radius, 2) end
function Parts.isWet(stage: any, x: number, z: number): boolean
	local c = stage.fight.arena:at(x, z)
	return c ~= nil and c.wet > 0.15
end
function Parts.near(a: any, b: any, r: number): boolean return (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 <= r * r end
-- The nearest of a list to a place, among those that pass the test.
function Parts.nearest(list: { any }, at: any, test: ((any) -> boolean)?): any
	local best, d0 = nil, math.huge
	for _, o in list do
		local p = o.f or o -- an enemy's brain knows its fighter as f
		local d = (p.x - at.x) ^ 2 + (p.z - at.z) ^ 2
		if d < d0 and (not test or test(o)) then best, d0 = o, d end
	end
	return best
end

---------------------------------------------------------------- The bellows
-- A board: perches a flame can sit on, and bellows that each blow along one line. A gust carries the flame
-- to the next perch on the bellows' line. With no perch ahead it falls in the channel and starts over.
-- Perches and bellows are devices of the chapter; `way` of a bellows says where it blows.
export type Board = { start: string, goal: string, perches: { string }, bellows: { [string]: string } }
local function gust(stage: any, b: Board, id: string, from: string): string? -- the perch it lands on, "" = none, nil = not in its line
	local bellow, flame, way = stage.byId[id], stage.byId[from], WAY[b.bellows[id]]
	local dx, dz = flame.x - bellow.x, flame.z - bellow.z
	if math.abs(dx * way[2] - dz * way[1]) > 3 or dx * way[1] + dz * way[2] < 0 then return nil end
	local best, near = "", math.huge
	for _, p in b.perches do
		local q = stage.byId[p]
		local ex, ez = q.x - flame.x, q.z - flame.z
		local along = ex * way[1] + ez * way[2]
		if math.abs(ex * way[2] - ez * way[1]) < 3 and along > 1 and along < near then best, near = p, along end
	end
	return best
end
function Parts.flameTo(stage: any, b: Board, id: string)
	for _, p in b.perches do stage:set(p, p == id) end
	stage.data.flame = id
end
function Parts.blow(stage: any, b: Board, id: string)
	local to = b.bellows[id] and gust(stage, b, id, stage.data.flame)
	if not to then return end
	if to == "" then stage:say("wrong", {}); Parts.flameTo(stage, b, b.start) else Parts.flameTo(stage, b, to) end
end
-- The shortest list of bellows from where the flame is, or nil when there is none.
function Parts.way(stage: any, b: Board, from: string): { string }?
	local seen, list = { [from] = true }, { { at = from, way = {} :: { string } } }
	local n = 1
	while n <= #list do
		local s = list[n]
		n += 1
		if s.at == b.goal then return s.way end
		for id in b.bellows do
			local to = gust(stage, b, id, s.at)
			if to and to ~= "" and not seen[to] then
				seen[to] = true
				local way = table.clone(s.way)
				table.insert(way, id)
				table.insert(list, { at = to, way = way })
			end
		end
	end
	return nil
end

---------------------------------------------------------------- The Kennel Master
local function circle(r: number): any return { kind = "circle", range = 0, radius = r } end
local function lane(range: number, width: number): any return { kind = "lane", range = range, width = width } end
local function close(d: number): (any) -> boolean
	return function(b) for _, o in b:living() do if Parts.near(o, b.f, d) then return true end end return false end
end
local function prey(b: any): any return b.target and b.fight.fighters[b.target] or b:living()[1] end
local function toward(b: any, x: number, z: number, o: any): (number, number, number)
	local dx, dz = o.x - x, o.z - z
	local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
	return dx / d, dz / d, d
end
-- It stops where its prey stood, so whoever stands in a puddle brings it there.
local function charge(b: any): { any }
	local o = prey(b)
	local x, z, d = toward(b, b.f.x, b.f.z, o)
	return { { x = b.f.x, z = b.f.z, fx = x, fz = z, shape = lane(math.max(14, d + 3), 4.5) } }
end
-- Its paws leave fire behind, but not on wet ground.
local function tracks(time: number): any
	return { land = function(b, m)
		if Parts.isWet(b.stage, b.f.x, b.f.z) then b:say("steam", { x = b.f.x, z = b.f.z }) end
		for d = 5, m.shape.range - 4, 7 do
			local x, z = m.at.x + m.at.fx * d, m.at.z + m.at.fz * d
			if not Parts.isWet(b.stage, x, z) then b:zone(x, z, 3.5, { time = time, dps = 5 }) end
		end
	end }
end
local function howl(b: any)
	local s = b.stage
	if not s then return end
	-- One for each player, as weak in the third temple as in the first.
	for n = 1, b.players - s:enemies() do s:spawnFoe({ kind = "Hound", level = 1 - s.rank }, { x = if n == 1 then -46 else 46, z = -30 }) end
end
local function bite(delay: number): any
	return { id = "Bite", hit = { kind = "cone", range = 15, angle = 50 }, delay = delay, opening = 1.6, damage = 10, when = close(16) }
end
Parts.KennelMaster = {
	id = "KennelMaster", name = "story.Fire3.boss", element = "Fire", health = 440, size = 4, walk = 13, near = 9,
	-- Its coat burns too hot to strike, except where the ground is wet.
	take = function(b, _, _, k) return if b.stage and Parts.isWet(b.stage, b.f.x, b.f.z) then k else k * 0.25 end,
	phases = {
		{ untilHealth = 0.5, hint = "story.Fire3.h1", rest = 1, attacks = {
			{ id = "Charge", aim = charge, hit = lane(46, 4.5), delay = 1.1, active = 0.4, travel = "lane", opening = 4, damage = 11, on = tracks(4) },
			bite(0.75),
			{ id = "Howl", hit = { kind = "ring", range = 34, width = 2.5, inner = 4 }, delay = 1.1, active = 1.1, opening = 2, damage = 7, jump = true, on = { done = howl } },
		} },
		{ untilHealth = 0, hint = "story.Fire3.h2", rest = 0.8, attacks = {
			{ id = "Hunt", pose = "Charge", aim = charge, hit = lane(46, 4.5), count = 3, delay = 0.85, active = 0.35, travel = "lane", opening = 5, damage = 11, on = tracks(6) },
			bite(0.6),
			{ id = "Shake", aim = "random", marks = 9, hit = circle(6), delay = 1.2, opening = 2.2, damage = 10, leave = { time = 4, dps = 4 } },
			{ id = "Howl", hit = { kind = "ring", range = 40, width = 2.5, inner = 4 }, count = 2, gap = 0.8, delay = 1, active = 1.1, opening = 2, damage = 7, jump = true, on = { done = howl } },
		} },
	},
} :: Pattern.Def

---------------------------------------------------------------- The Forge Twins
-- One burning hammer for two smiths. stage.data.hammer = the id of the one who holds it.
local function holds(b: any): boolean return b.stage ~= nil and b.stage.data.hammer == b.def.id end
local function bare(b: any): boolean return not holds(b) end
local function brother(b: any): any
	for _, o in b.stage.bosses do if o ~= b and o.f.state ~= "dead" then return o end end
	return nil
end
local function pass(b: any, to: any)
	b.stage.data.hammer = to.def.id
	b.stage:say("hammer", { to = to.def.id })
end
-- The hammer flies to the other smith along a lane, and hits whoever stands between them.
local function throwLane(b: any): { any }
	local o = brother(b)
	if not o then return {} end
	local x, z, d = toward(b, b.f.x, b.f.z, o.f)
	return { { x = b.f.x, z = b.f.z, fx = x, fz = z, shape = lane(d, 3.5) } }
end
local function smith(id: string, name: string, health: number, first: boolean): Pattern.Def
	-- The one with the hammer hits hard and slowly, the other quickly and lightly.
	local function throw(delay: number, opening: number): any
		return { id = "Throw", aim = throwLane, hit = lane(40, 3.5), delay = delay, active = 0.4, opening = opening, damage = 12, guard = "perfect",
			when = function(b) return holds(b) and brother(b) ~= nil end,
			on = { land = function(b) local o = brother(b); if o then pass(b, o) end end } }
	end
	local slam: any = { id = "Slam", aim = "target", follow = 0.6, hit = circle(8), delay = 1.3, travel = "mark", opening = 3, damage = 18, guard = "perfect", when = holds, leave = { time = 4, dps = 5 }, knock = { down = true, lift = 26, push = 30 } }
	local swing: any = { id = "Swing", hit = { kind = "cone", range = 15, angle = 75 }, delay = 1, opening = 2.4, damage = 15, when = function(b) return holds(b) and close(17)(b) end }
	local jab: any = { id = "Jab", hit = { kind = "cone", range = 11, angle = 40 }, delay = 0.7, opening = 1.6, damage = 7, when = function(b) return bare(b) and close(13)(b) end }
	local coals: any = { id = "Coals", aim = "target", hit = circle(5), count = 2, gap = 0.7, delay = 1.1, opening = 1.6, damage = 7, when = bare, leave = { time = 3, dps = 4 } }
	local wave: any = { id = "Anvil", hit = { kind = "ring", range = 40, width = 2.5, inner = 4 }, delay = 1.2, active = 1.2, opening = 2.6, damage = 10, jump = true, when = holds }
	local one, two = { slam, swing, throw(1, 2) }, { wave, slam, swing, throw(0.8, 1.6) }
	for _, list in { one, two } do table.insert(list, jab); table.insert(list, coals) end
	return {
		id = id, name = name, element = "Fire", health = health, size = 2.4, walk = 11, near = 8,
		-- Whoever holds the hammer is hot and hard to hurt; the other is the one to go for.
		take = function(b, _, _, k) return if holds(b) and b.mode ~= "open" then k * 0.5 else k end,
		phases = { { untilHealth = 0.5, hint = "story.Fire6.h1", rest = if first then 1.6 else 2.4, attacks = one }, { untilHealth = 0, hint = "story.Fire6.h2", rest = if first then 1.2 else 1.8, attacks = two } },
	}
end
Parts.Twins = { smith("SmithBram", "story.Fire6.bram", 650, true), smith("SmithBryn", "story.Fire6.bryn", 650, false) }
Parts.pass, Parts.brother = pass, brother

---------------------------------------------------------------- The Firebird
local HIGH = 20
-- A dive goes right through its prey, from one side of the roost to the other, each from a new direction.
local function dive(long: number, width: number): (any, number) -> { any }
	return function(b, n)
		local o = prey(b)
		if not o then return {} end
		if n == 1 then b.data.angle = b.rng() * math.pi * 2 else b.data.angle += math.rad(100 + b.rng() * 40) end
		local fx, fz = math.sin(b.data.angle), math.cos(b.data.angle)
		return { { x = o.x - fx * long / 2, z = o.z - fz * long / 2, fx = fx, fz = fz, shape = lane(long, width) } }
	end
end
-- Between attacks it circles above the roost.
local function circling(b: any, dt: number)
	if b.mode ~= "rest" then return end
	b.data.round = (b.data.round or 0) + dt * 0.9
	local x, z = math.sin(b.data.round) * 32, math.cos(b.data.round) * 32
	b.f.x += (x - b.f.x) * math.min(1, dt * 2)
	b.f.z += (z - b.f.z) * math.min(1, dt * 2)
end
-- It hovers over the middle and comes down there.
local function middle(b: any, dt: number)
	if b.mode == "open" then return end
	b.f.x -= b.f.x * math.min(1, dt * 2)
	b.f.z -= b.f.z * math.min(1, dt * 2)
end
-- Feathers: one for each player, the rest anywhere.
local function feathers(count: number): (any, number) -> { any }
	return function(b)
		local out = {}
		for _, o in b:living() do table.insert(out, { x = o.x, z = o.z }) end
		for _ = 1, count do
			local r, w = math.sqrt(b.rng()) * 46, b.rng() * math.pi * 2
			table.insert(out, { x = math.cos(w) * r, z = math.sin(w) * r })
		end
		return out
	end
end
local BURN = { time = 6, dps = 2 }
Parts.Firebird = {
	id = "Firebird", name = "story.guardian.Fire", element = "Fire", health = 1040, size = 4.5,
	phases = {
		{ untilHealth = 0.67, y = HIGH, hint = "story.Fire9.h1", rest = 1.2, each = circling, attacks = {
			{ id = "Dive", aim = dive(84, 5), hit = lane(84, 5), y = HIGH, count = 3, delay = 1, active = 0.5, travel = "lane", opening = 6, damage = 12, leave = BURN },
			{ id = "QuickDive", pose = "Dive", aim = dive(84, 5), hit = lane(84, 5), y = HIGH, count = 3, delay = 0.8, active = 0.45, travel = "lane", opening = 6, damage = 12, leave = BURN },
		} },
		{ untilHealth = 0.34, y = HIGH, hint = "story.Fire9.h2", rest = 1.2, each = middle, attacks = {
			{ id = "Feathers", aim = feathers(8), hit = circle(7), y = HIGH, count = 4, gap = 0.9, delay = 1.2, opening = 5, damage = 10, leave = BURN },
			{ id = "Wings", aim = function(b, n) return { { x = b.f.x, z = b.f.z, shape = { kind = "circle", range = 0, radius = n * 17, inner = (n - 1) * 17 } } } end, hit = circle(17), y = HIGH, count = 3, gap = 0.9, delay = 1.3, opening = 4, damage = 12, everyone = true },
		} },
		{ untilHealth = 0, y = HIGH, hint = "story.Fire9.h3", rest = 1, each = circling, attacks = {
			{ id = "LongDive", aim = dive(116, 13), hit = lane(116, 13), y = HIGH, delay = 1.3, active = 0.6, travel = "lane", opening = 7, damage = 25, guard = "perfect", leave = { time = 6, dps = 2.5, radius = 6 } },
			{ id = "Embers", aim = feathers(5), hit = circle(7), y = HIGH, count = 2, gap = 0.9, delay = 1.1, opening = 0, damage = 10, leave = BURN },
		} },
	},
} :: Pattern.Def
return Parts
