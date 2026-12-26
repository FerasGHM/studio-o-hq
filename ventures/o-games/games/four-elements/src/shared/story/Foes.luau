--!strict
-- The ordinary enemies of the story: four kinds everywhere and two for each temple. Each is a fighter with
-- a small brain and one special rule. They press the same buttons a player can; special attacks are
-- warned on the ground by a light Pattern. Pure. Stage spawns and steps them.
local Moves = require("../rules/Moves")
local Pattern = require("./Pattern")

export type Kind = {
	name: string, -- Strings key
	hp: number, power: number, -- at level 1; share of a player's damage
	style: string, -- "melee" | "shoot" | "guard" | "dance" | "dive" | "drift"
	turn: number?, -- degrees a second it can turn; nil = at once
	pace: number?, -- share of a player's walking speed
	size: number?, -- extra reach against it, for big bodies
	front: number?, back: number?, -- damage multiplier from the front and from behind
	string: number?, -- strikes in one go
	rest: number?, -- seconds between two attacks
	special: ((any) -> Pattern.Phase)?, -- a warned attack of its own
	body: string?, -- creature to draw; nil = a grey fighter
}
local function circle(r: number): any return { kind = "circle", range = 0, radius = r } end
local function near(b: any, d: number): boolean
	local f = b.f
	for _, o in b:living() do if (o.x - f.x) ^ 2 + (o.z - f.z) ^ 2 <= d * d then return true end end
	return false
end
local function free(d: number): (any) -> boolean
	return function(b) return near(b, d) and b.data.foe:mayAttack() end
end
local function phase(rest: number, attacks: { any }): any return { untilHealth = 0, rest = rest, attacks = attacks } end
-- Hidden, then up at the player's feet, then open. `leap` = how it moves there.
local function diver(id: string, radius: number, more: any): (any) -> any
	return function(foe)
		local a = {
			id = id, aim = "target", follow = 0.55, hit = circle(radius), delay = 1.3, opening = 2.6, damage = 20, knock = { lift = 40, push = 12, stun = 0.7 },
			when = function(b) return b.data.foe:mayAttack() end,
			on = { land = function(b, m) foe:appear(m.at.x, m.at.z) end },
		}
		for k, v in more do (a :: any)[k] = v end
		return phase(2.2, { a })
	end
end

-- A creature of the pools comes up in the wet ground nearest to its prey, so standing on dry ground helps.
-- Where nothing is wet it goes for the prey itself.
local function pools(b: any): { any }
	local o, near = nil, math.huge
	for _, p in b:living() do
		local d = (p.x - b.f.x) ^ 2 + (p.z - b.f.z) ^ 2
		if d < near then o, near = p, d end
	end
	if not o then return {} end
	local arena = b.fight.arena
	local at, best = { x = o.x, z = o.z }, math.huge
	for i, c in arena.cells do
		if c.wet > 0.2 or c.base == "Pool" then
			local x, z = arena:centre(i)
			local d = (x - o.x) ^ 2 + (z - o.z) ^ 2
			if d < best then at, best = { x = x, z = z }, d end
		end
	end
	return { at }
end

local Foes = {}
Foes.__index = Foes
Foes.KINDS = {
	Brawler = { name = "story.foe.Brawler", hp = 40, power = 0.75, style = "melee", string = 4, rest = 1.4, special = function() return phase(3.5, {
		{ id = "Rush", hit = { kind = "lane", range = 22, width = 3 }, delay = 0.7, active = 0.22, opening = 1, damage = 16, travel = "lane", when = function(b) return not near(b, 9) and free(24)(b) end } }) end },
	Thrower = { name = "story.foe.Thrower", hp = 30, power = 0.8, style = "shoot", rest = 2.6 },
	Warden = { name = "story.foe.Warden", hp = 55, power = 0.8, style = "guard", turn = 130, pace = 0.75, string = 2, rest = 2 },
	Dancer = { name = "story.foe.Dancer", hp = 42, power = 0.7, style = "dance", string = 2, rest = 1.1 },
	-- Emberhold
	Hound = { name = "story.foe.Hound", hp = 26, power = 0.6, style = "melee", string = 2, rest = 1.6, body = "Hound", special = function() return phase(2.4, {
		{ id = "Pounce", hit = { kind = "lane", range = 24, width = 2.5 }, delay = 0.55, active = 0.22, opening = 1.1, damage = 13, travel = "lane", element = "Fire", leave = { time = 4, dps = 4, element = "Fire" }, when = free(24) } }) end },
	Wisp = { name = "story.foe.Wisp", hp = 5, power = 0, style = "drift", pace = 0.45, body = "Wisp" },
	-- Tidewatch
	Crab = { name = "story.foe.Crab", hp = 50, power = 0.8, style = "melee", turn = 75, pace = 0.6, front = 0, string = 0, size = 1.5, body = "Crab", special = function() return phase(1.6, {
		{ id = "Pinch", hit = { kind = "cone", range = 10, angle = 45 }, delay = 0.6, opening = 1.3, damage = 16, when = free(9) } }) end },
	Eel = { name = "story.foe.Eel", hp = 30, power = 0.7, style = "dive", body = "Eel", special = diver("Leap", 5, { element = "Water", aim = pools }) },
	-- Stonereach
	Sentinel = { name = "story.foe.Sentinel", hp = 85, power = 1, style = "melee", turn = 70, pace = 0.45, front = 0.25, size = 1.5, string = 0, body = "Sentinel", special = function() return phase(1.8, {
		{ id = "Pound", hit = circle(9), delay = 1, opening = 1.8, damage = 24, guard = "perfect", knock = { down = true, lift = 24, push = 30 }, when = free(9) } }) end },
	Burrower = { name = "story.foe.Burrower", hp = 38, power = 0.8, style = "dive", body = "Burrower", special = diver("Surface", 5.5, { element = "Earth" }) },
	-- Skyhaven
	Hawk = { name = "story.foe.Hawk", hp = 24, power = 0.7, style = "dive", body = "Hawk", special = diver("Dive", 4.5, { element = "Air", delay = 1.1, damage = 16, opening = 2.2 }) },
	WindDancer = { name = "story.foe.WindDancer", hp = 52, power = 0.65, style = "dance", string = 3, rest = 1.2 },
} :: { [string]: Kind }
Foes.TEMPLE = { Fire = { "Hound", "Wisp" }, Water = { "Crab", "Eel" }, Earth = { "Sentinel", "Burrower" }, Air = { "Hawk", "WindDancer" } }
local SHOT = { Fire = "Crescent", Water = "Crescent", Earth = "StoneShot", Air = "Crescent" }

-- What a fighter of this kind brings into the fight, for Session:add.
function Foes.kit(kind: string, element: string): any
	return { sets = { { skills = { if Foes.KINDS[kind].style == "shoot" then SHOT[element] else Moves.Skills[element][1].id }, ult = "", lead = if Foes.KINDS[kind].style == "shoot" then Moves.ById[SHOT[element]].element else element, name = "" } } }
end
function Foes.health(kind: string, level: number): number return Foes.KINDS[kind].hp * (1 + 0.12 * (level - 1)) end

-- opts: rng, scale (health), power, tokens = { free = n } shared by everyone who fights together,
-- place(id, x, z), say(kind, info)
function Foes.new(kind: string, level: number, fight: any, f: any, opts: any): any
	local k = Foes.KINDS[kind]
	local self = setmetatable({
		kind = kind, k = k, level = level, fight = fight, f = f, rng = opts.rng, opts = opts, name = k.name, gone = 0, rest = 0.5 + opts.rng() * 1.5, left = 0, press = 0, side = if opts.rng() < 0.5 then 1 else -1,
		wait = 0, holds = 0, hidden = false, fx = f.fx, fz = f.fz, last = f.hp, quarry = nil :: any, pattern = nil :: any,
	}, Foes)
	f.maxHp = (if opts.hp then opts.hp * (1 + 0.12 * (level - 1)) else Foes.health(kind, level)) * (opts.scale or 1)
	f.hp, self.last = f.maxHp, f.maxHp
	f.power = k.power * (0.5 + 0.05 * level) * (opts.power or 1)
	f.size = k.size
	if k.front or k.back then
		f.take = function(from: any): number
			local dx, dz = from.x - f.x, from.z - f.z
			local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
			if (dx * f.fx + dz * f.fz) / d > 0.2 and (not self.pattern or self.pattern.mode ~= "open") then return k.front or 1 end
			return k.back or 1
		end
	end
	if k.special then
		self.pattern = Pattern.new(fight, f, { id = kind, name = kind, element = f.element, health = f.maxHp, phases = { k.special(self) } }, { rng = opts.rng, light = true })
		self.pattern.data.foe = self
	end
	if k.style == "dive" then self:hide() end
	return self
end

-- Only a few may attack at once; the others wait their turn around the player.
function Foes.mayAttack(self: any): boolean
	local t = self.opts.tokens
	if self.holds > 0 then return true end
	if t.free <= 0 then return false end
	t.free -= 1
	self.holds = 2.5
	return true
end
local function release(self: any)
	if self.holds > 0 then self.holds = 0; self.opts.tokens.free += 1 end
end
function Foes.hide(self: any)
	self.hidden = true
	self.opts.say("foe", { id = self.f.id, hidden = true })
end
function Foes.appear(self: any, x: number, z: number)
	self.hidden = false
	self.f.invuln = 0
	self.opts.place(self.f.id, x, z)
	self.opts.say("foe", { id = self.f.id, hidden = false, x = x, z = z })
end

-- After every fight step.
function Foes.step(self: any, dt: number, events: { any })
	local f = self.f
	if self.holds > 0 then
		self.holds -= dt
		if self.holds <= 0 then self.opts.tokens.free += 1 end
	end
	if f.state == "dead" then
		release(self)
		if self.pattern then self.pattern:clear() end
		return
	end
	f.energy = 100
	if self.hidden then f.invuln = 0.2; f.burnT = 0 end
	local p = self.pattern
	if p then
		local before = p.mode
		for _, m in p:step(dt) do
			if m.kind ~= "boss" then self.opts.say(m.kind, m.info) elseif m.info.mode ~= before then self.opts.say("pose", { id = f.id, mode = m.info.mode, attack = m.info.attack, time = m.info.time }) end
		end
		local mark = p.marks[1]
		if mark and mark.landed and not mark.pushed and mark.attack.travel == "lane" then
			mark.pushed = true
			local v = mark.shape.range / 0.22
			table.insert(events, { type = "impulse", id = f.id, x = mark.at.fx * v, y = 0, z = mark.at.fz * v, set = true })
		end
		if before == "open" and p.mode == "rest" and self.k.style == "dive" then self:hide() end
	end
	if self.k.style == "drift" and f.hp < self.last then
		-- An Ash Wisp bursts into fire when struck, unless the ground under it is wet.
		f.hp = 0
	elseif self.kind == "WindDancer" and f.state == "idle" then
		for _, o in self.fight.fighters do
			if o ~= f and o.kin == "WindDancer" and o.state ~= "dead" and (o.x - f.x) ^ 2 + (o.z - f.z) ^ 2 < 14 ^ 2 then f.hp = math.min(f.maxHp, f.hp + f.maxHp * 0.03 * dt) end
		end
	end
	self.last = f.hp
end

local function toward(self: any, me: any, x: number, z: number): (number, number, number)
	local dx, dz = x - me.x, z - me.z
	local d = math.max(0.05, math.sqrt(dx * dx + dz * dz))
	return dx / d, dz / d, d
end
-- What it does this step: the same buttons a player has. `foe` = the nearest opponent.
function Foes.input(self: any, _fight: any, me: any, foe: any, dt: number): any
	local k, rng = self.k, self.rng
	local out: any = { moveX = 0, moveZ = 0, faceX = self.fx, faceZ = self.fz }
	local aim = self.quarry or foe -- a lantern, a lit kiln, a post: whatever the chapter sent it for
	if not aim then return out end
	local ux, uz, d = toward(self, me, aim.x, aim.z)
	if k.turn then
		-- A slow turner can be walked around.
		local now, want = math.atan2(self.fx, self.fz), math.atan2(ux, uz)
		local diff = (want - now + math.pi) % (2 * math.pi) - math.pi
		now += math.clamp(diff, -math.rad(k.turn) * dt, math.rad(k.turn) * dt)
		self.fx, self.fz = math.sin(now), math.cos(now)
	else self.fx, self.fz = ux, uz end
	out.faceX, out.faceZ = self.fx, self.fz
	local p = self.pattern
	if p and (p.mode == "show" or p.mode == "open") then
		if p.mode == "show" and p.marks[1] and p.marks[1].at then out.faceX, out.faceZ = toward(self, me, p.marks[1].at.x + p.marks[1].at.fx, p.marks[1].at.z + p.marks[1].at.fz) end
		self.fx, self.fz = out.faceX, out.faceZ
		return out
	end
	if self.hidden then return out end
	if me.state == "stun" or me.state == "knocked" then
		if k.style == "dance" and me.comboHits >= 3 and me.escapeCd <= 0 and rng() < 0.02 then out.dash, out.moveX, out.moveZ = true, -uz * self.side, ux * self.side end
		return out
	end
	local pace = k.pace or 0.9
	self.rest -= dt
	self.press -= dt
	if rng() < 0.3 * dt then self.side = -self.side end
	local function go(x: number, z: number, s: number?) out.moveX, out.moveZ = x * pace * (s or 1), z * pace * (s or 1) end
	if self.quarry then
		if d > 3 then go(ux, uz) end
		return out
	end
	if k.style == "drift" then go(ux, uz, if d > 2 then 1 else 0); return out end
	if k.style == "shoot" then
		if d < 16 then go(-ux, -uz) elseif d > 36 then go(ux, uz) else go(-uz * self.side, ux * self.side, 0.6) end
		if self.rest <= 0 and d < 60 and me.state == "idle" and self:mayAttack() then
			self.rest = (k.rest or 2) * (0.8 + 0.5 * rng())
			me.cds = {}
			out.skill = 1
		end
		return out
	end
	-- In the middle of a string: finish it.
	if self.left > 0 then
		if self.press <= 0 then
			if d > 9 then self.left = 0
			else
				out.strike = true
				self.press = 0.3
				self.left -= 1
			end
		end
		if d > 5 then go(ux, uz) end
		if self.left == 0 then
			self.rest = (k.rest or 1.5) * (0.8 + 0.5 * rng())
			if k.style == "dance" and me.dashCd <= 0 then out.dash, out.moveX, out.moveZ = true, -ux, -uz end
		end
		return out
	end
	if k.style == "guard" then out.guard = self.rest > 0 or d > 8 end
	if self.rest <= 0 and (k.string or 0) > 0 and d < 26 and self:mayAttack() then
		if d > 6 then
			go(ux, uz, 1)
			if k.style == "dance" and d > 10 and me.dashCd <= 0 then out.dash, out.moveX, out.moveZ = true, ux, uz end
		else self.left, self.press, out.guard = k.string or 1, 0.25, false end -- a breath before the first blow
		return out
	end
	-- Waiting: come near, then circle.
	local keep = if (k.string or 0) == 0 then 5 elseif k.style == "guard" then 7 else 12
	if d > keep + 3 then go(ux, uz) elseif d < keep - 3 then go(-ux, -uz, 0.7) else go(-uz * self.side, ux * self.side, 0.5) end
	return out
end
return Foes
