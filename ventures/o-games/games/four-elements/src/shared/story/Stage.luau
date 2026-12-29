--!strict
-- Runs one chapter: its steps in order, enemies, devices, moving rooms, bosses, knock-outs, checkpoints.
-- Pure. Session calls before() and after() around every fight step; `world` does what needs Roblox.
-- A chapter is a table (types below); how to write one is in README.md here.
local Types = require("../api/Types")
local Brain = require("../rules/Brain")
local Lesson = require("../rules/Lesson")
local Course = require("./Course")
local Foes = require("./Foes")
local Pattern = require("./Pattern")
local Ride = require("./Ride")
local Skills = require("../content/Skills")

export type Spot = { x: number, z: number, y: number? }
export type Line = string | { who: string?, key: string, args: any? } -- who: "mentor" (default) | "ash" | "guardian" | a Strings key
export type Device = {
	id: string, kind: string, -- what it looks like: lever | wheel | plate | brazier | bell | mirror | post | trough | lantern | scale | chime | crystal | ball | none (drawn by the map)
	x: number, z: number, y: number?, radius: number?, -- radius: its own size, added to reach
	on: boolean?, -- how it starts
	by: string?, -- "strike" (default) | "stand" (on while someone stands on it) | "none" (only code changes it)
	toggle: boolean?, -- a second strike turns it off again
	time: number?, -- goes off by itself after this many seconds
	gives: string?, takes: string?, -- a carried thing: strike a device that gives it, touch one that takes it
	opens: string?, -- a named solid that is there while this is on
	closes: string?, -- a named solid that is gone while this is on
}
export type FoeSpec = { kind: string, count: number?, at: { Spot }?, level: number?, quarry: string?, name: string?, body: string?, hp: number? } -- quarry: a device id it goes for instead of the players; name, body, hp: in place of its kind's
-- A fighter with a real player's moves: Ash, the Hush, a mentor at your side. `phases`: its health is cut
-- into that many equal parts; a lost attempt starts again at the part reached, and turn(stage, rival, n)
-- runs when part n begins. power: share of a player's damage, default 0.6.
export type Rival = {
	name: string, level: number, hp: number, power: number?, kit: ((Stage_) -> any)?, look: string?,
	phases: number?, turn: ((Stage_, any, number) -> ())?, each: ((Stage_, any, number) -> ())?,
}
export type Step = {
	objective: string?, say: { Line }?, after: { Line }?, hint: string?,
	checkpoint: boolean?, -- where a failed attempt starts again; the first step, a boss and a rival always are one
	at: { Spot }?, -- where players stand when the step starts from a checkpoint
	-- What ends the step. Several together must all be met.
	waves: { { FoeSpec } }?, time: number?, reach: { x: number, y: number?, z: number, r: number }?, hold: { x: number, z: number, r: number, time: number }?,
	all: { string }?, order: { string }?, -- devices that must be on; in this order, or they all go off
	solved: ((Stage_) -> boolean)?, boss: Pattern.Def?, rival: Rival?,
	bosses: { Pattern.Def }?, -- instead of boss: several at once, each with its own bar and phases; all must fall
	-- What goes on meanwhile
	stream: { of: { FoeSpec }, alive: number, every: number, first: number? }?, -- keeps coming while the step lasts
	spawns: { Spot }?, -- where enemies come from; default: around the players
	hazards: Pattern.Phase?, -- warned blows by the room itself, as in a boss's phase
	allies: { Rival }?,
	route: { Course.Point }?, spots: { { x: number, y: number, z: number, r: number? } }?, -- a run: the way, and the safe spots on it
	-- A surface that rises and sends back whoever it covers. slow: it takes this share of speed instead.
	-- wave: it goes up and down by the clock alone; from and rate are not needed then.
	flood: { from: number?, rate: number?, to: number?, damage: number?, slow: number?, wave: { low: number, high: number, every: number }? }?,
	chase: { speed: number, lead: number, damage: number? }?, -- something that follows along the route
	ride: Ride.Ride?,
	wind: ((number, number, number, number) -> (number, number))?, -- (clock, x, z, boss phase) -> drift in studs a second; only of the clock, the client computes it too
	lifts: { { x: number, z: number, r: number, from: number, to: number, speed: number } }?, -- updrafts
	bend: number?, -- every shot turns this many radians a second, as in a whirlwind
	boarders: { { kind: string, s: number, side: number, level: number? } }?, -- enemies that jump onto the first player's cart at distance s of a ride; one blow throws them off
	lesson: string?, -- a lesson from rules/Lesson, taught in the fight with this step's rival
	quiet: number?, -- seconds before the next step; default: time to read `after`
	lost: ((Stage_) -> boolean)?, -- true = this attempt has failed
	start: ((Stage_) -> ())?, each: ((Stage_, number) -> ())?, done: ((Stage_) -> ())?,
	used: ((Stage_, any, any) -> ())?, -- a device was worked: (stage, device, fighter)
	-- For the test player: what to do next. { x, z, act = "strike" | "stand" | "fight" | "hit" | "jump", now? }
	-- jump: go to x, z over the gaps on the way.
	-- hit: strike from x, z in the direction fx, fz. now: even with an enemy or a boss close by.
	solve: ((Stage_, any) -> any)?,
}
export type Chapter = Types.Chapter & {
	ground: ((number, number) -> string)?, -- arena floor as in rules/Map, or nil when there are only solids
	reach: number?, -- how far the arena goes from its centre; default 52
	solids: { Course.Solid }?, devices: { Device }?, start: { Spot },
	steps: { Step }, bottom: number?, -- below this height is a fall
	sky: string?, music: string?,
}
export type Stage_ = any
export type World = {
	fight: any, rng: () -> number,
	spawn: (spec: any) -> any, -- { what = "foe" | "rival" | "ally" | "boss", name, team, kit, at, body, look, brain } -> fighter
	remove: (id: number) -> (), place: (id: number, x: number, y: number, z: number) -> (),
	say: (kind: string, info: any) -> (),
}

local Stage = {}
Stage.__index = Stage
Stage.LIVES, Stage.BACK, Stage.FALL = 3, 3, 12 -- knock-outs an attempt; seconds until you return; health a fall costs
Stage.FRIEND = 1.6 -- enemy health with two players
-- How enemies grow with the number of temples already finished (the story's order, not the temple).
Stage.RANK = { health = { 1, 1.15, 1.3, 1.35 }, power = { 1, 1.1, 1.2, 1.25 }, attackers = { 2, 2, 3, 3 }, speed = { 1, 1.08, 1.16, 1.16 } }

-- opts: rank 1 to 4, from = step to start at, phase = boss phase to start at, mine = the first player's kit
function Stage.new(chapter: Chapter, world: World, players: { any }, opts: any): Stage_
	local o = opts or {}
	local rank = math.clamp(o.rank or 1, 1, 4)
	local self = setmetatable({
		chapter = chapter, world = world, fight = world.fight, rng = world.rng, players = players, rank = rank, mine = o.mine,
		course = Course.new(chapter.solids or {}, if chapter.ground then function(x, z) return if math.max(math.abs(x), math.abs(z)) <= (chapter.reach or 52) + 8 then 0 else nil end else nil),
		t = 0, n = 0, step = nil :: any, since = 0, lives = 0, losses = 0, stuck = {} :: { [string]: number }, over = nil :: string?, checkpoint = math.clamp(o.from or 1, 1, #chapter.steps), phase = o.phase or 1, pause = 0,
		foes = {} :: { any }, gone = {} :: { any }, queue = {} :: { any }, wave = 0, nextFoe = 0, tokens = { free = 0 }, boss = nil :: any, bosses = {} :: { any }, reached = {} :: { number }, surface = nil :: any, aboard = 0, rival = nil :: any, allies = {} :: { any },
		devices = {} :: { any }, byId = {} :: { [string]: any }, carry = {} :: { [number]: string }, blows = {} :: { any }, held = 0, progress = 0,
		safe = {} :: { [number]: any }, down = {} :: { [number]: number }, flood = -1e3, chase = -1e3, riders = {} :: { [number]: any }, data = {} :: { [string]: any }, snap = nil :: any, clock = 0, quiet = 0, leaving = false, lesson = nil :: any,
	}, Stage)
	-- The room's own attacks come from nobody.
	self.nature = Pattern.new(self.fight, { id = 0, team = 2, x = 0, y = 0, z = 0, fx = 0, fz = 1, hp = 1, set = 1, solid = true, grounded = true, state = "idle", invuln = 0, ult = 0, energy = 0, guard = 0, stats = setmetatable({}, { __index = function() return 0 end }), landedBy = {}, setsHit = {} },
		{ id = "Room", name = "Room", element = chapter.temple or "Air", health = 1, phases = { { untilHealth = 0, attacks = {} } } }, { rng = world.rng, light = true, players = #players, reach = chapter.reach or 52 })
	for _, d in chapter.devices or {} do
		local x: any = table.clone(d)
		x.on, x.left, x.y = d.on == true, 0, d.y or 0
		table.insert(self.devices, x)
		self.byId[d.id] = x
		self:link(x)
	end
	for i, f in players do self.safe[f.id] = self:spot(chapter.start, i) end
	self:begin(math.clamp(o.from or 1, 1, #chapter.steps), true)
	return self
end

-- The arena floor under a chapter. Where there are only solids it is bare stone: nothing burns or slows up there.
function Stage.ground(chapter: Chapter): (number, number) -> string return chapter.ground or function() return "Stone" end end

-- What the air and the water do in a step, given the boss's phase. The screens ask the same question.
function Stage.weather(st: Step, phase: number): (any, any)
	local def: any = st.boss or (st.bosses and st.bosses[1])
	local p: any = def and def.phases[phase]
	return p and p.flood or st.flood, p and p.wind or st.wind
end
-- How far along a route a place is, and which way it goes there.
function Stage.way(route: { Course.Point }, x: number, y: number, z: number): (number, number, number)
	local s = Course.along(route, x, y, z)
	local _, dx, dz = Course.point(route, s)
	return s, dx, dz
end
function Stage.tide(flood: any, risen: number, t: number): number
	local w = flood.wave
	return if w then w.low + (w.high - w.low) * (0.5 - 0.5 * math.cos(2 * math.pi * t / w.every)) else risen
end

---------------------------------------------------------------- For chapter code
function Stage.say(self: Stage_, kind: string, info: any) self.world.say(kind, info) end
function Stage.line(self: Stage_, line: Line) self:say("line", if type(line) == "string" then { key = line, who = "mentor" } else { key = line.key, who = line.who or "mentor", args = line.args }) end
-- One warned blow at a place, at once: a falling rock, a bursting wisp. `more` = any field of an attack.
function Stage.blast(self: Stage_, x: number, z: number, radius: number, more: any?)
	local a: any = { id = "Blast", hit = { kind = "circle", range = 0, radius = radius }, delay = 0.8, opening = 0, damage = 14 }
	for k, v in more or {} do a[k] = v end
	return self.nature:put(a, { { x = x, z = z, y = a.y } })
end
function Stage.spawnFoe(self: Stage_, s: FoeSpec, at: Spot?): any
	local list = s.at or self.step.spawns
	local p = at or (if list then list[math.floor(self.rng() * #list) + 1] else self:around())
	local element = self.chapter.temple or (if self.mine then self.mine.sets[1].lead else "Air")
	local k = Foes.KINDS[s.kind]
	assert(k, "unknown enemy " .. s.kind)
	local level = (s.level or 1) + (self.rank - 1)
	local f = self.world.spawn({ what = "foe", kind = s.kind, name = s.name or k.name, team = 2, kit = Foes.kit(s.kind, element), at = self:stand(p), body = s.body or k.body, element = element })
	f.kin = s.kind
	local foe = Foes.new(s.kind, level, self.fight, f, {
		rng = self.rng, hp = s.hp, scale = Stage.RANK.health[self.rank] * (if #self.players > 1 then Stage.FRIEND else 1), power = Stage.RANK.power[self.rank], tokens = self.tokens,
		place = function(id, x, z)
			-- Its own storey first, where landings lie above each other.
			local y = self.course:floor(x, z, self.t, f.y + 4) or self.course:floor(x, z, self.t, 1e3) or 0
			self.world.place(id, x, y, z)
		end,
		say = function(kind, info) self:say(kind, info) end,
	})
	if s.quarry then foe.quarry = self.byId[s.quarry] end
	if f.brainOf then f.brainOf(foe) end
	f.home = f.y
	table.insert(self.foes, foe)
	return foe
end
-- Turns a device on or off and tells everyone.
function Stage.set(self: Stage_, id: string, on: boolean, state: any?)
	local d = self.byId[id]
	if d.on == on and state == nil then return end
	d.on, d.state, d.left = on, state, d.time or 0
	self:link(d)
	self:say("device", { id = id, on = on, state = state })
end
function Stage.on(self: Stage_, id: string): boolean return self.byId[id].on end
-- Moves a device: a rolling ball, a float on the tide.
function Stage.move(self: Stage_, id: string, x: number, z: number, y: number?)
	local d = self.byId[id]
	d.x, d.z, d.y = x, z, y or d.y
	self:say("moved", { id = id, x = x, y = d.y, z = z })
end
-- A creature that takes no part in the fight, drawn from client/story/bosses/<body>.luau or Bodies.
-- info: { body, x, y, z, fx, fz, pose? }; five times a second is enough, the screens smooth it. nil = gone.
function Stage.thing(self: Stage_, id: string, info: any)
	local m = if info then table.clone(info) else { gone = true }
	m.id = id
	self:say("thing", m)
end
function Stage.solid(self: Stage_, id: string, there: boolean)
	if self.course.on[id] == there then return end
	self.course:set(id, there)
	self:say("solid", { id = id, on = there })
end
function Stage.link(self: Stage_, d: any)
	if d.opens then self:solid(d.opens, d.on) end
	if d.closes then self:solid(d.closes, not d.on) end
end
function Stage.give(self: Stage_, f: any, what: string?)
	self.carry[f.id] = what
	self:say("carry", { id = f.id, what = what })
end
-- Health lost to the room, and a return to the last safe spot.
function Stage.slip(self: Stage_, f: any, damage: number?)
	self:lose(f, damage or Stage.FALL)
	if f.state ~= "dead" then self:back(f) end
end
function Stage.lose(self: Stage_, f: any, damage: number)
	f.hp -= damage
	self:say("hurt", { id = f.id, damage = damage })
	if f.hp <= 0 then f.hp, f.state, f.t, f.move = 0, "dead", 0, nil; self:say("fell", { id = f.id }) end
end
function Stage.back(self: Stage_, f: any)
	local s = self.safe[f.id]
	if f.state ~= "idle" then f.state, f.t, f.move = "idle", 0, nil end
	f.invuln = math.max(f.invuln, 1)
	self.world.place(f.id, s.x, s.y or 0, s.z)
	-- What follows drops back, so nobody returns into it.
	local st = self.step
	local flood = self:air()
	if flood and not flood.slow then self.flood = math.min(self.flood, (s.y or 0) - 14) end
	if st.chase then self.chase = math.min(self.chase, Course.along(st.route, s.x, s.y or 0, s.z) - st.chase.lead) end
	self:sync()
end
function Stage.living(self: Stage_): { any }
	local out = {}
	for _, f in self.players do if f.state ~= "dead" and not f.gone then table.insert(out, f) end end
	return out
end
function Stage.enemies(self: Stage_): number
	local n = #self.queue
	for _, e in self.foes do if e.f.state ~= "dead" then n += 1 end end
	return n
end

---------------------------------------------------------------- Inside
function Stage.spot(self: Stage_, list: { Spot }, i: number): any
	local s = list[(i - 1) % #list + 1]
	return self:stand(s)
end
-- A place to appear at: on the ground at or under the spot's own y, or on the highest ground there.
function Stage.stand(self: Stage_, p: Spot): any return { x = p.x, z = p.z, y = self.course:floor(p.x, p.z, self.t, p.y or 1e3) or p.y or 0 } end
function Stage.around(self: Stage_): Spot
	local reach, up = (self.chapter.reach or 52) - 4, self:living()
	local c = up[1] or self.safe[self.players[1].id]
	for try = 1, 24 do
		local a, d = self.rng() * math.pi * 2, (if try <= 12 then 22 else 8) + self.rng() * 10 -- nearer where there is little room
		local x, z = c.x + math.cos(a) * d, c.z + math.sin(a) * d
		local y = if math.abs(x) < reach and math.abs(z) < reach then self.course:floor(x, z, self.t, (c.y or 0) + 1) else nil -- on the player's own storey
		if y and y > (c.y or 0) - 12 and not self.course:blocked(x, z, self.t, y) then return { x = x, y = y, z = z } end
	end
	return { x = c.x, y = c.y, z = c.z } -- where someone stands, somebody else can stand
end
-- Where rising and following things are, for the screens.
function Stage.sync(self: Stage_) self:say("clock", { t = self.t, flood = if self:air() then self.flood else nil, chase = if self.step.chase then self.chase else nil }) end

function Stage.clear(self: Stage_)
	for _, e in self.foes do self.world.remove(e.f.id) end
	table.clear(self.foes); table.clear(self.queue); table.clear(self.blows)
	for _, a in self.allies do self.world.remove(a.f.id) end
	table.clear(self.allies)
	for _, b in self.bosses do b:clear(); self.world.remove(b.f.id) end
	table.clear(self.bosses)
	if self.rival then self.world.remove(self.rival.f.id) end
	self.boss, self.rival, self.lesson = nil, nil, nil
	local n = self.nature
	n:clear(); table.clear(n.loose); table.clear(n.zones)
	self:say("sweep", {})
	for id in self.carry do self:say("carry", { id = id }) end
	table.clear(self.carry)
end

function Stage.fighter(self: Stage_, what: string, r: Rival, team: number, i: number): any
	local kit = r.kit and r.kit(self) or { sets = { { skills = { Skills.of("skill", "Air", "basic")[1] }, ult = "", lead = "Air", name = "" } } }
	local list = self.step.spawns or { { x = 16 * (if team == 1 then -1 else 1), z = 8 * (i - 1) } }
	local p = list[(i - 1) % #list + 1]
	local brain: any = Brain.new(math.clamp(r.level + (if team == 2 then self.rank - 1 else 0), 1, 8), self.rng)
	local f = self.world.spawn({ what = what, name = r.name, team = team, kit = kit, at = self:stand(p), look = r.look, brain = brain })
	f.maxHp = r.hp * (if team == 2 then Stage.RANK.health[self.rank] * (if #self.players > 1 then Stage.FRIEND else 1) else 1)
	f.hp = f.maxHp
	f.power = r.power or 0.6 -- it has more health than you, so it hits less hard
	return { f = f, r = r, brain = brain, away = 0, phase = 1 }
end

-- Starts step n. again = after a loss, or when the chapter opens: everyone is put in place.
function Stage.begin(self: Stage_, n: number, again: boolean?)
	local st = self.chapter.steps[n]
	self.n, self.step, self.since, self.held, self.wave, self.progress = n, st, 0, 0, 0, 0
	if st.checkpoint or st.boss or st.bosses or st.rival or n == 1 or again then
		if self.checkpoint ~= n then self.phase = 1; table.clear(self.reached) end
		self.checkpoint = n
		if again and self.snap then
			for id, on in self.snap do if self.byId[id].on ~= on then self:set(id, on) end end
		end
		self.snap = {}
		for _, d in self.devices do self.snap[d.id] = d.on end
	end
	if again then
		self.lives = Stage.LIVES * #self.players
		for i, f in self.players do
			if f.gone then continue end
			local s = if st.at then self:spot(st.at, i) else self.safe[f.id]
			self.safe[f.id] = s
			if self.t > 0 or f.state == "dead" then self.fight:respawn(f.id, s.x, s.z) end
			self.down[f.id] = nil
			self.world.place(f.id, s.x, s.y, s.z)
		end
	end
	self.tokens.free = Stage.RANK.attackers[self.rank] + #self.players - 1
	self.nature.def.phases[1] = st.hazards or { untilHealth = 0, attacks = {} }
	self.nature.last, self.nature.mode, self.nature.t = 0, "rest", 0
	self.nextFoe = st.stream and st.stream.first or 1
	self.surface, self.aboard = nil, 0
	for _, s in self.safe do s.n, s.spot = nil, nil end
	self.flood = st.flood and st.flood.from or -1e3
	if st.chase then self.chase = -st.chase.lead end
	table.clear(self.riders)
	if st.ride then for _, f in self.players do self.riders[f.id] = Ride.new() end end
	self:say("step", { n = n, of = #self.chapter.steps, objective = st.objective, again = again, lives = if st.boss or st.bosses or st.rival then nil else self.lives })
	self:sync()
	if not again or self.t == 0 then for _, l in st.say or {} do self:line(l) end end
	for i, a in st.allies or {} do table.insert(self.allies, self:fighter("ally", a, 1, i)) end
	local defs = st.bosses or (if st.boss then { st.boss } else {})
	for i, def in defs do
		local phase = self.reached[i] or self.phase
		local at = if st.spawns then st.spawns[(i - 1) % #st.spawns + 1] else { x = 24 * (i - (#defs + 1) / 2), z = -20 }
		local f = self.world.spawn({ what = "boss", name = def.name, team = 2, kit = Foes.kit("Brawler", def.element), at = if def.floor then { x = at.x, y = def.floor, z = at.z } else self:stand(at), body = def.id, element = def.element })
		f.maxHp = def.health * Stage.RANK.health[self.rank] * (if #self.players > 1 then Stage.FRIEND else 1)
		f.power = Stage.RANK.power[self.rank]
		local b = Pattern.new(self.fight, f, def, { rng = self.rng, players = #self.players, speed = Stage.RANK.speed[self.rank], phase = math.clamp(phase, 1, #def.phases), reach = self.chapter.reach, stage = self })
		self.bosses[i] = b
		if phase == 0 then f.hp, f.state = 0, "dead" end -- one of several, beaten in an earlier attempt
		self:say("bossbar", { id = f.id, name = def.name, body = def.id, phases = #def.phases, phase = phase, i = i, of = #defs })
	end
	self.boss = self.bosses[1]
	if st.rival then
		self.rival = self:fighter("rival", st.rival, 2, 1)
		local r = self.rival
		r.phase = math.min(self.phase, st.rival.phases or 1)
		r.f.hp = r.f.maxHp * (1 - (r.phase - 1) / (st.rival.phases or 1))
		self:say("bossbar", { id = r.f.id, name = st.rival.name, phases = st.rival.phases or 1, phase = r.phase })
		if st.rival.turn then for n = 1, r.phase do st.rival.turn(self, r, n) end end
		if st.lesson then
			r.brain.p, r.brain.drill = Brain.Gentle, "stand"
			self.lesson = Lesson.new(st.lesson, self.players[1].id, r.brain)
		end
	end
	if st.start then st.start(self) end
end

-- Everything the step asks for is met.
function Stage.met(self: Stage_): boolean
	local st, asked = self.step, false
	if st.waves then
		asked = true
		if self.wave < #st.waves or self:enemies() > 0 then return false end
	end
	if st.time then asked = true; if self.since < st.time then return false end end
	if st.hold then asked = true; if self.held < st.hold.time then return false end end
	if st.reach then
		asked = true
		local up = self:living()
		if #up == 0 then return false end
		for _, f in up do if (f.x - st.reach.x) ^ 2 + (f.z - st.reach.z) ^ 2 > st.reach.r ^ 2 or math.abs(f.y - (st.reach.y or f.y)) > 7 then return false end end
	end
	for _, id in st.all or st.order or {} do asked = true; if not self.byId[id].on then return false end end
	if st.solved then asked = true; if not st.solved(self) then return false end end
	for _, b in self.bosses do asked = true; if b.f.state ~= "dead" then return false end end
	if st.rival then asked = true; if self.rival.f.state ~= "dead" then return false end end
	if st.ride then
		asked = true
		for _, b in self.riders do if b.s < Course.length(st.route) - 1 then return false end end
	end
	return asked
end

function Stage.fail(self: Stage_)
	self.losses += 1
	local st = self.step
	local up = nil -- the first boss still standing
	for i, b in self.bosses do
		self.reached[i] = if b.f.state == "dead" then 0 else b.phase
		if b.f.state ~= "dead" then up = up or b end
	end
	local where = self.n .. "." .. (if up then up.phase elseif self.rival then self.rival.phase else 0)
	self.stuck[where] = (self.stuck[where] or 0) + 1
	if up then self.phase = up.phase elseif self.rival then self.phase = self.rival.phase end
	local hint = if up then up.def.phases[up.phase].hint else st.hint
	self.pause = 2
	self:say("failed", { losses = self.losses, back = Stage.BACK })
	-- After three losses at the same place the mentor offers one hint.
	if self.stuck[where] == 3 and hint then self:say("hint", { key = hint }) end
end

-- A device was struck, touched or stood on by a fighter.
function Stage.use(self: Stage_, d: any, f: any)
	local st = self.step
	if d.gives then
		if self.carry[f.id] ~= d.gives and (d.on or d.by == "none") then self:give(f, d.gives) end
	elseif d.takes then return
	elseif d.toggle then self:set(d.id, not d.on)
	elseif not d.on then self:set(d.id, true)
	elseif d.time then d.left = d.time end
	self:say("struck", { id = d.id })
	if st.order and table.find(st.order, d.id) then
		-- Out of order: all go out.
		for _, id in st.order do
			if id == d.id then break end
			if not self.byId[id].on then
				for _, other in st.order do self:set(other, false) end
				self:say("wrong", {})
				break
			end
		end
	end
	if st.used then st.used(self, d, f) end
end

local function reaches(f: any, d: any): boolean
	local dx, dz = d.x - f.x, d.z - f.z
	local n = math.sqrt(dx * dx + dz * dz)
	if n > 8 + (d.radius or 1) or math.abs(d.y - f.y) > 8 then return false end
	return n < 3 + (d.radius or 1) or (dx * f.fx + dz * f.fz) / n > 0.35
end
local function runDevices(self: Stage_, events: { any }, dt: number)
	for _, e in events do
		if e.type == "move" and e.id then
			for _, f in self.players do if f.id == e.id then table.insert(self.blows, { f = f, t = e.startup + 0.03 }) end end
		elseif (e.type == "hit" or e.type == "ko") and self.carry[e.id] then
			self:give(self.fight.fighters[e.id], nil) -- a blow knocks it out of your hands
		end
	end
	for n = #self.blows, 1, -1 do
		local b = self.blows[n]
		b.t -= dt
		if b.t > 0 then continue end
		table.remove(self.blows, n)
		if b.f.state == "stun" or b.f.state == "knocked" or b.f.state == "dead" then continue end
		-- One blow works one device: the nearest in front.
		local best, d0 = nil, math.huge
		for _, d in self.devices do
			if (d.by or "strike") == "strike" and not d.takes and reaches(b.f, d) then
				local r = (d.x - b.f.x) ^ 2 + (d.z - b.f.z) ^ 2
				if r < d0 then best, d0 = d, r end
			end
		end
		if best then self:use(best, b.f) end
	end
	for _, d in self.devices do
		if d.by == "stand" then
			local on = false
			for _, f in self:living() do if (f.x - d.x) ^ 2 + (f.z - d.z) ^ 2 <= (d.radius or 3) ^ 2 and math.abs(f.y - d.y) < 3 then on = true; if not d.on then self:use(d, f) end end end
			if d.on and not on and not d.time then self:set(d.id, false) end
			if on and d.time then d.left = d.time end
		end
		if d.takes and not d.on then
			for _, f in self:living() do
				if self.carry[f.id] == d.takes and (f.x - d.x) ^ 2 + (f.z - d.z) ^ 2 <= (4 + (d.radius or 1)) ^ 2 and math.abs(f.y - d.y) < 8 then
					self:give(f, nil)
					self:set(d.id, true)
					if self.step.order and table.find(self.step.order, d.id) then
						for _, id in self.step.order do
							if id == d.id then break end
							if not self.byId[id].on then for _, o in self.step.order do self:set(o, false) end; self:say("wrong", {}); break end
						end
					end
					if self.step.used then self.step.used(self, d, f) end
				end
			end
		end
		if d.on and d.time then
			d.left -= dt
			if d.left <= 0 then self:set(d.id, false) end
		end
	end
end

local function runFoes(self: Stage_, events: { any }, dt: number)
	-- Whoever was thrown up onto a ledge, away from everybody, walks off its edge after two seconds.
	for _, e in self.foes do
		local f, below = e.f, false
		if f.y > f.home + 6 then
			below = true
			for _, p in self:living() do if p.y > f.y - 6 then below = false end end
		end
		if not below then f.stranded, f.drops = 0, nil else f.stranded = (f.stranded or 0) + dt; f.drops = f.stranded > 2 or nil end
	end
	local st = self.step
	-- The next wave comes when the last one is beaten; its members arrive one after another.
	if st.waves and self.wave < #st.waves and self:enemies() == 0 then
		self.wave += 1
		self.nextFoe = if self.wave == 1 then 0.5 else 2
		for _, s in st.waves[self.wave] do for i = 1, s.count or 1 do table.insert(self.queue, { s = s, at = if s.at then s.at[(i - 1) % #s.at + 1] else nil }) end end
		self:say("wave", { n = self.wave, of = #st.waves })
	end
	self.nextFoe -= dt
	if self.nextFoe <= 0 then
		if #self.queue > 0 then
			local q = table.remove(self.queue, 1) :: any
			self:spawnFoe(q.s, q.at)
			self.nextFoe = 0.6
		elseif st.stream and self:enemies() < st.stream.alive + #self.players - 1 then
			self:spawnFoe(st.stream.of[math.floor(self.rng() * #st.stream.of) + 1])
			self.nextFoe = st.stream.every
		end
	end
	for n = #self.foes, 1, -1 do
		local e = self.foes[n]
		e:step(dt, events)
		if e.f.state == "dead" then
			if e.gone == 0 and e.kind == "Wisp" then
				local c = self.fight.arena:at(e.f.x, e.f.z)
				if not (c and c.wet > 0.2) then self:blast(e.f.x, e.f.z, 7, { id = "Burst", element = "Fire", delay = 0.7, y = e.f.y }) end
			end
			e.gone += dt
			if e.gone > 1.6 then self.world.remove(e.f.id); table.remove(self.foes, n) end
		elseif e.f.y < (self.chapter.bottom or -50) then e.f.hp, e.f.state = 0, "dead" end
	end
	for _, a in self.allies do
		if a.f.state == "dead" then
			a.away += dt
			if a.away > 8 then
				a.away = 0
				local s = self.safe[self.players[1].id]
				self.fight:respawn(a.f.id, s.x, s.z)
				self.world.place(a.f.id, s.x, s.y, s.z)
			end
		end
	end
end

-- Enemies on the first player's cart. They hold on until a blow lands.
function Stage.board(self: Stage_, st: Step)
	local r = self.riders[self.players[1].id]
	local list = st.boarders :: any
	if not r then return end
	while list[self.aboard + 1] and r.s >= list[self.aboard + 1].s do
		self.aboard += 1
		local b = list[self.aboard]
		local foe = self:spawnFoe({ kind = b.kind, level = b.level }, Ride.place(st.route :: any, r))
		foe.f.aboard = b
		foe.whole = foe.f.hp
	end
	for _, e in self.foes do
		local f = e.f
		if not f.aboard or f.state == "dead" then continue end
		local p, dx, dz = Ride.place(st.route :: any, { s = r.s, side = math.clamp(f.aboard.side, -(st.ride :: any).half, (st.ride :: any).half), up = r.up, hop = 0 } :: any)
		f.x, f.y, f.z, f.grounded = p.x + dx * 2, p.y, p.z + dz * 2, true
		if f.hp < e.whole then
			f.aboard, f.hp, f.state, f.t, f.move = nil, 0, "dead", 0, nil
			self:say("fell", { id = f.id, off = true })
		end
	end
end

local function runRoom(self: Stage_, dt: number)
	local st, bottom = self.step, self.chapter.bottom
	local flood = self:air()
	if flood ~= self.surface then self.surface = flood; if flood then self.flood = flood.from or -1e3; self:sync() end end
	if flood then self.flood = math.min(flood.to or 1e4, self.flood + (flood.rate or 0) * dt) end
	local tide = if flood and not flood.slow then Stage.tide(flood, self.flood, self.t) else nil
	if st.bend then
		local c, s = math.cos(st.bend * dt), math.sin(st.bend * dt)
		for _, shot in self.fight.shots do shot.dx, shot.dz = shot.dx * c - shot.dz * s, shot.dx * s + shot.dz * c end
	end
	if st.boarders then self:board(st) end
	if st.chase then self.chase += st.chase.speed * dt end
	for _, f in self:living() do
		if st.ride then
			local b = self.riders[f.id]
			local before = b.s
			b.s = b.now or b.s + st.ride.speed * dt
			for _, m in Ride.met(st.ride, b, before) do
				if m.it.kind ~= "ring" and m.hit then self:lose(f, st.ride.damage or 14); self:say("bump", { id = f.id, kind = m.it.kind })
				elseif m.it.kind == "ring" and m.hit then self:say("ring", { id = f.id, n = b.rings }) end
			end
			continue
		end
		if f.grounded then
			local _, i = self.course:floor(f.x, f.z, self.t, f.y + 0.5)
			if i then
				local s = self.chapter.solids[i]
				if s.crumble and not (self.course.broken[i] and self.t < self.course.broken[i] + s.crumble + Course.BACK) then self.course:tread(i, self.t); self:say("crumble", { i = i, t = self.t }) end
			end
			for n, s in st.spots or {} do
				if self.safe[f.id].spot ~= st.spots[n] and n > (self.safe[f.id].n or 0) and (f.x - s.x) ^ 2 + (f.z - s.z) ^ 2 <= (s.r or 6) ^ 2 and math.abs(f.y - s.y) < 4 then
					self.safe[f.id] = { x = s.x, y = s.y, z = s.z, n = n, spot = s }
					self:say("safe", { id = f.id, n = n, of = #st.spots })
				end
			end
		end
		if bottom and f.y < bottom then self:slip(f)
		elseif tide and f.y < tide - 1 then self:slip(f, flood.damage)
		elseif st.chase and Course.along(st.route, f.x, f.y, f.z) < self.chase then self:slip(f, st.chase.damage) end
		if st.hold and (f.x - st.hold.x) ^ 2 + (f.z - st.hold.z) ^ 2 <= st.hold.r ^ 2 then self.held += dt / #self:living() end
	end
end

local function runRival(self: Stage_, events: { any }, dt: number)
	local r = self.rival
	local spec, parts = r.r, r.r.phases or 1
	if self.lesson then
		local me = self.players[1]
		local said = self.lesson:step(self.fight, events, self.inputs[me.id] or { moveX = 0, moveZ = 0 }, dt)
		if said then self:taught(said) end
	end
	-- Between two parts of its health it is safe for a moment; no burst skips one.
	local floor = r.f.maxHp * (1 - r.phase / parts)
	if r.phase < parts and r.f.hp <= floor then
		r.phase += 1
		if r.f.state == "dead" then r.f.state, r.f.t = "idle", 0 end
		r.f.hp, r.f.invuln = floor, 1.5
		self:say("bossbar", { id = r.f.id, name = spec.name, phases = parts, phase = r.phase })
		if spec.turn then spec.turn(self, r, r.phase) end
	end
	if spec.each then spec.each(self, r, dt) end
end
function Stage.taught(self: Stage_, said: any)
	self:say("lesson", said)
	if said.step == "end" then self.lesson = nil end
end
-- The player skips the lesson.
function Stage.skip(self: Stage_) if self.lesson then local said = self.lesson:skip(self.fight); if said then self:taught(said) end end end

-- One fall ends the attempt here, unless a friend still stands.
function Stage.last(self: Stage_): boolean return self.boss ~= nil or self.rival ~= nil end
local function runKnockouts(self: Stage_, dt: number)
	local up = 0
	for _, f in self.players do
		if f.gone then continue end
		if f.state ~= "dead" then up += 1; continue end
		if not self.down[f.id] then
			self.down[f.id] = Stage.BACK
			self.lives -= 1
			self:say("lives", { left = if self:last() then nil else math.max(0, self.lives), id = f.id })
		elseif not self:last() and self.lives > 0 then
			self.down[f.id] -= dt
			if self.down[f.id] <= 0 then
				self.down[f.id] = nil
				local s = self.safe[f.id]
				self.fight:respawn(f.id, s.x, s.z)
				self:back(f)
				up += 1
			end
		end
	end
	local final = self:last() or self.lives <= 0
	if up == 0 and final then self:fail() end
end

-- Session's hook, before each fight step.
function Stage.before(self: Stage_, _fight: any, inputs: any, _dt: number)
	self.inputs = inputs
	if self.step.ride then
		for _, f in self.players do local b, i = self.riders[f.id], inputs[f.id]; if b and i then b.duck = i.guard == true end end
	end
end
-- After each fight step. May add events.
function Stage.after(self: Stage_, fight: any, events: { any }, dt: number)
	if self.over then return end
	self.t += dt
	self.clock += dt
	if self.clock >= 2 then self.clock = 0; self:sync() end
	if self.pause > 0 then
		self.pause -= dt
		if self.pause <= 0 then self:clear(); self:begin(self.checkpoint, true) end
		return
	end
	local st = self.step
	if self.leaving then
		self.quiet -= dt
		-- A fall during the last words costs nothing, but it still ends on firm ground.
		local bottom = self.chapter.bottom
		for _, f in self:living() do if bottom and f.y < bottom then self:back(f) end end
		if self.quiet > 0 then return end
		self:advance()
		return
	end
	self.since += dt
	runDevices(self, events, dt)
	runFoes(self, events, dt)
	runRoom(self, dt)
	for _, m in self.nature:step(dt) do if m.kind ~= "boss" then self:say(m.kind, m.info) end end
	for _, b in self.bosses do for _, m in b:step(dt) do self:say(m.kind, m.info) end end
	if self.rival then runRival(self, events, dt) end
	if st.each then st.each(self, dt) end
	if st.lost and st.lost(self) then self:fail(); return end
	runKnockouts(self, dt)
	if self.pause > 0 then return end
	if not self.leaving and self:met() then
		if st.done then st.done(self) end
		for _, l in st.after or {} do self:line(l) end
		self.leaving, self.quiet = true, st.quiet or 3 * #(st.after or {})
		self:clear()
		if self.quiet <= 0 then self:advance() end
	end
end
function Stage.advance(self: Stage_)
	self.leaving, self.phase = false, 1
	if self.n >= #self.chapter.steps then
		self.over = "won"
		self:say("end", { won = true, time = self.t, losses = self.losses })
		return
	end
	for _, f in self.players do
		if f.state == "dead" and not f.gone then
			local s = self.safe[f.id]
			self.fight:respawn(f.id, s.x, s.z)
			self:back(f)
		end
		self.down[f.id] = nil
	end
	self:begin(self.n + 1)
end
-- Nobody wins until the chapter says so.
function Stage.result(self: Stage_): number? return if self.over then 1 else nil end

---------------------------------------------------------------- Asked by whoever moves the bodies
function Stage.floor(self: Stage_, x: number, z: number, y: number): number? return (self.course:floor(x, z, self.t, y)) end
function Stage.drift(self: Stage_, f: any): (number, number)
	local _, wind = self:air()
	if wind and f.state ~= "dead" then return wind(self.t, f.x, f.z, if self.boss then self.boss.phase else 1) end
	return 0, 0
end
function Stage.air(self: Stage_): (any, any) return Stage.weather(self.step, if self.boss then self.boss.phase else 1) end
function Stage.speed(self: Stage_, f: any): number
	local k = math.min(self.nature:slow(f.x, f.z), 1 - self.course:wade(f.x, f.z, self.t, f.y))
	local flood = self:air()
	if flood and flood.slow and f.y < Stage.tide(flood, self.flood, self.t) - 0.5 then k = math.min(k, 1 - flood.slow) end
	for _, b in self.bosses do k = math.min(k, b:slow(f.x, f.z)) end
	return k
end
function Stage.lift(self: Stage_, f: any): number?
	for _, l in self.step.lifts or {} do
		if (f.x - l.x) ^ 2 + (f.z - l.z) ^ 2 <= l.r ^ 2 and f.y >= l.from - 1 and f.y < l.to then return l.speed end
	end
	return nil
end
return Stage
