--!strict
-- The attack patterns of every large enemy: mid-bosses, temple Guardians and Guardian Fights.
-- A boss is a table (Boss below): phases, each a list of attacks. An attack is shown on the ground,
-- lands, and leaves the boss open for a fixed time. Pure: it moves the boss's fighter and hits
-- through the fight rules, and returns messages for the screens. How to use it: README.md here.
local Types = require("../api/Types")
local Shapes = require("./Shapes")

export type Frame = Shapes.Frame
export type Mark = { attack: Attack, at: Frame, shape: Shapes.Shape, show: number, t: number, active: number, prey: number?, prey2: number?, struck: { [number]: boolean }, landed: boolean, id: number }
export type Attack = {
	id: string,
	telegraph: Shapes.Shape?, -- what is drawn; nil = the hit shape, which is nearly always right
	hit: Shapes.Shape,
	delay: number, -- seconds shown before it lands, never under 0.35
	active: number?, -- seconds it stays dangerous; default 0.15. Rings and sweeps run through this time
	opening: number, -- seconds the boss stands open afterwards; 0 only when another attack follows at once
	damage: number,
	guard: string?, -- "yes" (default) | "perfect": a plain guard breaks | "no": only moving helps
	jump: boolean?, -- does not hit anyone who is off the ground
	knock: { push: number?, lift: number?, stun: number?, down: boolean? }?,
	-- Where it is placed. "boss": on the boss, facing its target (default) | "target" | "every" player |
	-- "far": from the boss at whoever is farthest | "pair": on two players, who must part | "centre" |
	-- "random": `marks` places | a list of frames, one per repeat | a function returning frames
	aim: any?,
	marks: number?,
	follow: number?, -- the mark follows its player until this many seconds before it lands
	count: number?, gap: number?, -- repeats, and seconds between them; without a gap they come one after another
	travel: string?, -- "lane": the boss runs the lane as it lands | "mark": it comes down on the mark
	y: number?, openY: number?, -- the boss's height while showing, and while open (default 0)
	open: number?, -- damage multiplier while open after this attack
	leave: { time: number, dps: number?, slow: number?, element: string?, radius: number? }?, -- stays on the ground
	everyone: boolean?, minPlayers: number?,
	pose: string?, -- animation; default the attack's id
	element: string?,
	when: ((Boss_) -> boolean)?, -- skipped while this is false
	on: { show: ((Boss_, { Mark }) -> ())?, land: ((Boss_, Mark) -> ())?, done: ((Boss_, number) -> ())? }?, -- done gets the number of players hit
	script: string?,
}
export type Phase = {
	untilHealth: number, -- the phase ends at this share of health; 0 for the last
	attacks: { Attack }, hint: string?,
	order: string?, -- "cycle" (default: always the same order, so it can be learned) | "shuffle"
	rest: number?, -- seconds between an opening and the next attack; default 0.8
	closed: number?, -- damage multiplier outside openings; default 1. 0 = only openings count
	y: number?, -- height between attacks
	enter: ((Boss_) -> ())?, each: ((Boss_, number) -> ())?,
	flood: any?, wind: any?, -- in a chapter: replace the step's while this phase lasts
}
export type Def = {
	id: string, name: string, element: string, health: number, phases: { Phase },
	size: number?, -- how far its body reaches from its centre
	walk: number?, -- speed between attacks; 0 = stays
	floor: number?, -- the height of the ground it fights on, for a boss on a platform; every other height here counts from it
	near: number?, -- it stops walking this far from its target
	take: ((Boss_, any, any, number) -> number)?, -- (boss, attacker, move, multiplier) -> multiplier: shields and weak spots
}
export type Zone = { id: number, x: number, z: number, radius: number, left: number, dps: number, slow: number, element: string }
export type Boss_ = any

local serial = 0 -- numbers of marks and zones, unique in the whole server
local Pattern = {}
Pattern.__index = Pattern
Pattern.TELEGRAPH = 0.35 -- no attack is shown for less
Pattern.SHIFT = 2 -- seconds between two phases in which nothing hurts the boss
Pattern.DROP = 130 -- studs a second when it comes down for an opening or goes up again

-- opts: rng, players (how many the fight was started for), speed (telegraphs are this much faster),
-- phase (start here, after a loss), reach (distance of the arena edge from the centre).
-- light: for an ordinary enemy's special attack. It can be stunned and pushed, and a hit interrupts it.
function Pattern.new(fight: any, f: any, def: Def, opts: { rng: () -> number, players: number?, speed: number?, phase: number?, reach: number?, light: boolean?, stage: any? }): Boss_
	local self = setmetatable({
		fight = fight, f = f, def = def, rng = opts.rng, players = opts.players or 1, speed = opts.speed or 1, reach = opts.reach or 52,
		phase = opts.phase or 1, mode = "rest", t = 0, last = 0, attack = nil :: Attack?, marks = {} :: { Mark }, loose = {} :: { Mark }, zones = {} :: { Zone },
		placed = 0, hits = 0, openFor = 0, openK = 1, target = nil :: number?, bag = {} :: { number }, out = {} :: { any }, data = {} :: { [string]: any }, time = 0, light = opts.light == true, floor = def.floor or 0, stage = opts.stage,
	}, Pattern)
	if self.light then return self end
	f.solid, f.size = true, def.size or 3
	f.maxHp = f.maxHp or def.health
	f.hp = f.maxHp * (if self.phase > 1 then def.phases[self.phase - 1].untilHealth else 1)
	f.y = self.floor + (def.phases[self.phase].y or 0)
	f.take = function(from: any, move: any): number return Pattern.takes(self, from, move) end
	local enter = def.phases[self.phase].enter
	if enter then enter(self) end
	return self
end

---------------------------------------------------------------- For attack functions
-- Sends a message to every player's screen.
function Pattern.say(self: Boss_, kind: string, info: any) table.insert(self.out, { kind = kind, info = info }) end
-- Opens the boss now for `time` seconds, whatever it was doing: a charge into a wall, a broken pillar.
function Pattern.open(self: Boss_, time: number, multiplier: number?)
	self:clear()
	self.openFor, self.openK = time, multiplier or 1
	self:turn("open")
end
-- Something that stays on the ground and burns or slows whoever stands in it.
function Pattern.zone(self: Boss_, x: number, z: number, radius: number, z_: { time: number, dps: number?, slow: number?, element: string? }): Zone
	serial += 1
	local z2 = { id = serial, x = x, z = z, radius = radius, left = z_.time, dps = z_.dps or 0, slow = z_.slow or 0, element = z_.element or self.def.element }
	table.insert(self.zones, z2)
	self:say("zone", { id = z2.id, x = x, z = z, radius = radius, time = z_.time, element = z2.element, slow = z2.slow > 0 })
	return z2
end
function Pattern.living(self: Boss_): { any }
	local out = {}
	for _, o in self.fight.fighters do if o.team ~= self.f.team and o.state ~= "dead" then table.insert(out, o) end end
	return out
end
-- Strikes one player as this attack, through the ordinary rules. x, z = where the blow comes from.
function Pattern.strike(self: Boss_, a: Attack, o: any, x: number, z: number): string
	local k = a.knock or {}
	local m = {
		id = a.id, name = a.id, element = a.element or self.def.element, startup = 0, active = 0, recovery = 0, cooldown = 1, energy = 0, damage = a.damage,
		stun = k.stun or 0.6, push = k.push or 30, lift = k.lift or 12, knockdown = k.down, breaksGuard = a.guard == "perfect", shape = { kind = "sphere", range = 0, radius = 0 },
	}
	-- Coming from behind makes a blow that no guard stops.
	if a.guard == "no" then x, z = o.x - o.fx, o.z - o.fz end
	local got = self.fight:hit(self.f, o, m, x, z)
	o.hurtBy[0] = nil -- the room itself (fighter 0) earns no assists
	return got
end
function Pattern.clear(self: Boss_)
	for _, m in self.marks do if not m.landed then self:say("unmark", { id = m.id }) end end
	table.clear(self.marks)
end

---------------------------------------------------------------- Inside
local function unit(x: number, z: number): (number, number)
	local d = math.sqrt(x * x + z * z)
	if d < 1e-3 then return 0, 1 end
	return x / d, z / d
end
function Pattern.turn(self: Boss_, mode: string)
	self.mode, self.t = mode, 0
	local a = self.attack
	self:say("boss", { id = self.f.id, mode = mode, attack = if a and mode ~= "rest" then a.pose or a.id else nil, phase = self.phase, time = if mode == "open" then self.openFor elseif mode == "show" and a then self:wait(a) elseif mode == "shift" then Pattern.SHIFT else nil })
end
-- How long an attack is really shown.
function Pattern.wait(self: Boss_, a: Attack): number return math.max(Pattern.TELEGRAPH, a.delay / self.speed) end

function Pattern.takes(self: Boss_, from: any, move: any): number
	if self.mode == "shift" then return 0 end
	local k = if self.mode == "open" then self.openK else self.def.phases[self.phase].closed or 1
	return if self.def.take then self.def.take(self, from, move, k) else k
end

local function nearest(self: Boss_, far: boolean?): any
	local best, d0 = nil, if far then -1 else math.huge
	for _, o in self:living() do
		local d = (o.x - self.f.x) ^ 2 + (o.z - self.f.z) ^ 2
		if (far and d > d0) or (not far and d < d0) then best, d0 = o, d end
	end
	return best
end
-- With several players the boss picks a new one for each attack, so nobody can hide behind a friend.
local function choose(self: Boss_)
	local up = self:living()
	if #up == 0 then self.target = nil; return end
	local at = math.floor(self.rng() * #up) + 1
	if #up > 1 and up[at].id == self.target then at = at % #up + 1 end
	self.target = up[at].id
end
local function prey(self: Boss_): any
	local o = self.target and self.fight.fighters[self.target]
	return if o and o.state ~= "dead" then o else nearest(self)
end

local function pick(self: Boss_): Attack?
	local p = self.def.phases[self.phase]
	for _ = 1, #p.attacks * 2 do
		local i
		if p.order == "shuffle" then
			if #self.bag == 0 then
				for n = 1, #p.attacks do table.insert(self.bag, n) end
				for n = #self.bag, 2, -1 do
					local j = math.floor(self.rng() * n) + 1
					self.bag[n], self.bag[j] = self.bag[j], self.bag[n]
				end
				if self.bag[#self.bag] == self.last and #self.bag > 1 then self.bag[1], self.bag[#self.bag] = self.bag[#self.bag], self.bag[1] end
			end
			i = table.remove(self.bag) :: number
		else
			i = self.last % #p.attacks + 1
		end
		self.last = i
		local a = p.attacks[i]
		if (a.minPlayers or 1) <= self.players and (not a.when or a.when(self)) then return a end
	end
	return nil
end

-- Puts marks of an attack on given spots. Used by the boss's own turns, and by anyone who wants a single
-- warned blow at any time: boss:put(attack, { { x, z } }) lands by itself while the boss goes on.
function Pattern.put(self: Boss_, a: Attack, frames: { any }, list: { Mark }?, tx: number?, tz: number?): { Mark }
	local into = list or self.loose
	local show, new = self:wait(a), {}
	for _, at in frames do
		serial += 1
		local shape = at.shape or a.hit
		local m: Mark = { attack = a, at = { x = at.x, z = at.z, fx = at.fx or tx or 0, fz = at.fz or tz or 1, y = at.y or self.def.floor }, shape = shape, show = show, t = 0, active = a.active or 0.15, prey = at.prey, prey2 = at.prey2, struck = {}, landed = false, id = serial }
		table.insert(into, m)
		table.insert(new, m)
		self:say("telegraph", { id = m.id, shape = a.telegraph or shape, x = m.at.x, z = m.at.z, y = m.at.y, fx = m.at.fx, fz = m.at.fz, delay = show, active = m.active, element = a.element or self.def.element, jump = a.jump, guard = a.guard, follow = if a.follow then m.prey else nil, lock = a.follow, pair = m.prey2 })
	end
	return new
end
-- Puts this repeat's marks on the ground and shows them.
local function place(self: Boss_, a: Attack, n: number)
	local f, o = self.f, prey(self)
	if not o then return end
	local frames: { any } = {}
	local aim = a.aim or "boss"
	local tx, tz = unit(o.x - f.x, o.z - f.z)
	if type(aim) == "function" then frames = aim(self, n)
	elseif type(aim) == "table" then frames = { aim[(n - 1) % #aim + 1] }
	elseif aim == "boss" then frames = { { x = f.x, z = f.z, fx = tx, fz = tz } }
	elseif aim == "target" then frames = { { x = o.x, z = o.z, fx = tx, fz = tz, prey = o.id } }
	elseif aim == "every" then for _, p in self:living() do table.insert(frames, { x = p.x, z = p.z, fx = tx, fz = tz, prey = p.id }) end
	elseif aim == "far" then
		local p = nearest(self, true)
		local x, z = unit(p.x - f.x, p.z - f.z)
		frames = { { x = f.x, z = f.z, fx = x, fz = z } }
	elseif aim == "pair" then
		local up = self:living()
		if #up >= 2 then
			local i = math.floor(self.rng() * #up) + 1
			local p, q = up[i], up[i % #up + 1]
			frames = { { x = p.x, z = p.z, fx = 0, fz = 1, prey = p.id, prey2 = q.id }, { x = q.x, z = q.z, fx = 0, fz = 1, prey = q.id, prey2 = p.id } }
		end
	elseif aim == "centre" then
		local x, z = unit(o.x, o.z)
		frames = { { x = 0, z = 0, fx = x, fz = z } }
	elseif aim == "random" then
		for _ = 1, a.marks or 1 do
			local r, w = math.sqrt(self.rng()) * (self.reach - 4), self.rng() * math.pi * 2
			table.insert(frames, { x = math.cos(w) * r, z = math.sin(w) * r, fx = tx, fz = tz })
		end
	else error("unknown aim " .. tostring(aim)) end
	local new = self:put(a, frames, self.marks, tx, tz)
	if new[1] then f.fx, f.fz = new[1].at.fx, new[1].at.fz end
	if a.on and a.on.show then a.on.show(self, new) end
end

local function begin(self: Boss_)
	choose(self)
	local a = pick(self)
	if not a then self.t = 0; return end
	self.attack, self.placed, self.hits = a, 0, 0
	self:turn("show")
end

-- One mark's life: shown, followed, landed, gone. False once it is over.
local function runMark(self: Boss_, m: Mark, dt: number): boolean
	local a, f = m.attack, self.f
	m.t += dt
	local left = m.show - m.t
	if left > 0 then
		local o = m.prey and self.fight.fighters[m.prey]
		if a.follow and o and o.state ~= "dead" and left > a.follow then m.at.x, m.at.z = o.x, o.z end
		if a.travel and not self.light then -- get to where the attack starts
			local k = math.min(1, dt / math.max(dt, left))
			f.x += (m.at.x - f.x) * k
			f.z += (m.at.z - f.z) * k
		end
		return true
	end
	if not m.landed then
		m.landed = true
		self:say("land", { id = m.id, attack = a.pose or a.id })
		if a.on and a.on.land then a.on.land(self, m) end
		if self.mode ~= "show" and not table.find(self.loose, m) then return false end -- the function opened the boss
	end
	local k = math.clamp(-left / m.active, 0, 1)
	if a.travel == "lane" and not self.light then -- the host of an ordinary enemy moves it (Foes)
		local limit = self.reach
		f.x = math.clamp(m.at.x + m.at.fx * m.shape.range * k, -limit, limit)
		f.z = math.clamp(m.at.z + m.at.fz * m.shape.range * k, -limit, limit)
		f.y = self.floor
	elseif a.travel == "mark" and not self.light then f.x, f.z, f.y = m.at.x, m.at.z, self.floor end
	for _, o in self:living() do
		if m.struck[o.id] then continue end
		if m.at.y and math.abs(o.y - m.at.y) > 6 then continue end -- another level
		if a.jump and (not o.grounded or o.y > (m.at.y or 0) + 1.5) then continue end
		local reached
		if m.prey2 then -- a pair: whoever is marked is hit when the two still stand together
			local q = self.fight.fighters[m.prey2]
			reached = o.id == m.prey and q.state ~= "dead" and (o.x - q.x) ^ 2 + (o.z - q.z) ^ 2 <= (m.shape.radius or 8) ^ 2
		else
			-- The boss's own body tramples along a lane, so only the part it has reached is dangerous.
			reached = Shapes.inside(m.shape, m.at, k, o.x, o.z)
			if reached and a.travel == "lane" and not self.light then reached = (o.x - m.at.x) * m.at.fx + (o.z - m.at.z) * m.at.fz <= m.shape.range * k + (f.size or 3) end
		end
		if reached then
			m.struck[o.id] = true
			local from = if a.travel == "lane" then m.at elseif m.shape.kind == "circle" then { x = m.at.x, z = m.at.z } else { x = f.x, z = f.z }
			local got = self:strike(a, o, from.x, from.z)
			if got == "hit" then self.hits += 1 end
		end
	end
	if -left < m.active then return true end
	if a.leave then
		local s = m.shape
		local r = a.leave.radius or s.radius or s.width or 5
		if s.kind == "lane" then
			for d = r, s.range, r * 1.6 do self:zone(m.at.x + m.at.fx * d, m.at.z + m.at.fz * d, r, a.leave) end
		else self:zone(m.at.x, m.at.z, r, a.leave) end
	end
	return false
end

local function runZones(self: Boss_, dt: number)
	for n = #self.zones, 1, -1 do
		local z = self.zones[n]
		z.left -= dt
		if z.left <= 0 then table.remove(self.zones, n) end
	end
	if #self.zones == 0 then return end
	for _, o in self:living() do
		local dps = 0
		for _, z in self.zones do if (o.x - z.x) ^ 2 + (o.z - z.z) ^ 2 <= z.radius ^ 2 then dps = math.max(dps, z.dps) end end -- overlapping strips do not add up
		if dps > 0 and o.grounded and o.invuln <= 0 then
			o.hp = math.max(1, o.hp - dps * dt) -- like burning ground: it weakens but never knocks out
			o.burnT = 0.3
		end
	end
end
-- Ground speed multiplier from what the boss left behind.
function Pattern.slow(self: Boss_, x: number, z: number): number
	local k = 1
	for _, s in self.zones do if s.slow > 0 and (x - s.x) ^ 2 + (z - s.z) ^ 2 <= s.radius ^ 2 then k = math.min(k, 1 - s.slow) end end
	return k
end

-- Call once after every fight step. Returns this step's messages: { kind, info }.
function Pattern.step(self: Boss_, dt: number): { { kind: string, info: any } }
	self.out = {}
	local f, def = self.f, self.def
	if f.state == "dead" then
		if self.mode ~= "dead" then self:clear(); table.clear(self.zones); self:turn("dead") end
		return self.out
	end
	self.time += dt
	self.t += dt
	local p = def.phases[self.phase]
	runZones(self, dt)
	for n = #self.loose, 1, -1 do if not runMark(self, self.loose[n], dt) then table.remove(self.loose, n) end end
	if self.light and f.state ~= "idle" then
		if self.mode ~= "rest" and f.state ~= "guard" then self:clear(); self:turn("rest") end
		return self.out
	end
	if self.phase < #def.phases and f.hp <= p.untilHealth * f.maxHp then
		-- No burst can skip a phase.
		f.hp = p.untilHealth * f.maxHp
		self:clear()
		table.clear(self.zones)
		self:say("sweep", {})
		self.phase += 1
		self.last, self.attack = 0, nil
		table.clear(self.bag)
		self:turn("shift")
		p = def.phases[self.phase]
		if p.enter then p.enter(self) end
	end
	if p.each then p.each(self, dt) end
	local a = self.attack
	local height = p.y or 0
	if self.mode == "rest" then
		local o = prey(self)
		if o then
			local dx, dz = unit(o.x - f.x, o.z - f.z)
			f.fx, f.fz = dx, dz
			local d = math.sqrt((o.x - f.x) ^ 2 + (o.z - f.z) ^ 2)
			if def.walk and not self.light and d > (def.near or 8) then f.x += dx * def.walk * dt; f.z += dz * def.walk * dt end
		end
		if self.t >= (p.rest or 0.8) and o then begin(self) end
	elseif self.mode == "show" and a then
		height = a.y or height
		local count = a.count or 1
		local gap = a.gap or self:wait(a) + (a.active or 0.15)
		while self.placed < count and self.t >= self.placed * gap do
			self.placed += 1
			place(self, a, self.placed)
		end
		for n = #self.marks, 1, -1 do
			local m = self.marks[n]
			if not runMark(self, m, dt) then table.remove(self.marks, table.find(self.marks, m) or n) end
			if self.mode ~= "show" then break end
		end
		if self.mode == "show" and self.placed >= count and #self.marks == 0 then
			if a.on and a.on.done then a.on.done(self, self.hits) end
			if self.mode == "show" then
				if a.opening > 0 then
					self.openFor, self.openK = a.opening, a.open or 1
					self:turn("open")
				else
					-- The next attack follows at once. The room (fighter 0) has no openings, so it always rests.
					self:turn("rest")
					if f.id ~= 0 then self.t = p.rest or 0.8 end
				end
			end
		end
	elseif self.mode == "open" then
		height = (a and a.openY) or 0
		if self.t >= self.openFor then self:turn("rest") end
	elseif self.mode == "shift" and self.t >= Pattern.SHIFT then self:turn("rest") end
	if self.light then return self.out end -- its host moves an ordinary enemy
	-- Marks that bring the boss down set its height themselves.
	height += self.floor
	if not (self.mode == "show" and a and a.travel and self.marks[1] and self.marks[1].landed) then f.y += math.clamp(height - f.y, -Pattern.DROP * dt, Pattern.DROP * dt) end
	f.grounded = math.abs(f.y - self.floor) <= 0.05
	f.x, f.z = math.clamp(f.x, -self.reach, self.reach), math.clamp(f.z, -self.reach, self.reach)
	return self.out
end

---------------------------------------------------------------- Checks for a boss's table; run it in your tests
function Pattern.check(def: Def): { string }
	local bad = {}
	local function no(text: string) table.insert(bad, def.id .. ": " .. text) end
	if def.health <= 0 then no("no health") end
	local last = 1
	for n, p in def.phases do
		local where = "phase " .. n .. " "
		if p.untilHealth >= last then no(where .. "ends above the phase before") end
		last = p.untilHealth
		if n == #def.phases and p.untilHealth ~= 0 then no("the last phase must end at 0") end
		if not p.hint then no(where .. "has no hint") end
		local ordinary, everyone, opening, ids = 0, 0, false, {}
		for _, a in p.attacks do
			local name = where .. a.id .. " "
			if ids[a.id] then no(name .. "is listed twice; use count, or another id") end
			ids[a.id] = true
			if a.delay < Pattern.TELEGRAPH then no(name .. "is shown for under " .. Pattern.TELEGRAPH .. " s") end
			local wrong = Shapes.problem(a.hit) or (a.telegraph and Shapes.problem(a.telegraph))
			if wrong then no(name .. wrong) end
			if (a.hit.kind == "ring" or a.hit.kind == "sweep") and not (a.active and a.active >= 0.3) then no(name .. "needs `active`, the seconds it runs") end
			if a.guard and a.guard ~= "yes" and a.guard ~= "perfect" and a.guard ~= "no" then no(name .. "has an unknown guard") end
			if a.travel == "lane" and a.hit.kind ~= "lane" then no(name .. "travels a lane it does not have") end
			if a.opening > 0 then opening = true end
			if not a.minPlayers then
				ordinary += 1
				if a.everyone then everyone += 1 end
			end
		end
		if ordinary == 0 then no(where .. "has no attack for one player") end
		if not opening then no(where .. "never opens") end
		if everyone > ordinary / 2 then no(where .. "threatens everyone with more than half of its attacks") end
	end
	return bad
end
return Pattern
