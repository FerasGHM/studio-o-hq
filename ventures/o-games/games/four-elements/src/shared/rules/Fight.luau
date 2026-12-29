--!strict
-- Combat rules. Pure logic with no Roblox APIs: the host feeds in positions and
-- inputs, calls step(), then plays the returned events (velocity, effects, sound).
-- The numbers are in content/FightRules and content/Skills; what they are for is in plan/fight.md.
--   local fight = Fight.new(arena, rng)
--   local f = fight:add(team, kit)        any time, also in the middle of a fight
--   fight:step(dt, { [f.id] = input })    -> events, see api/Events
--   fight:respawn(id, x, z, hp?)          a clean fighter in the same seat; statistics are kept
--   fight:hit(from, target, move, x, z)   a blow that is not one of the fighter's own moves
--   fight:speed(f), fight:gravity(f)      for whatever moves the bodies
-- The host may set: fight.edge (distance of the arena edge), fight.brawl (slow healing, escape
-- refund) and fight.past(attackerId, targetId) -> x, y, z, where the attacker saw the target.
local FightRules = require("../content/FightRules")
local Moves = require("./Moves")
local Arena = require("./Arena")

local Fight = {}
Fight.__index = Fight

Fight.K = FightRules
local K = FightRules
local PUSH_TIME = 0.22 -- how long a push carries a body
local WALL_ROOM, WALL_WAIT, WALL_AGAIN = 1.5, 0.8, 0.3 -- half a body's width; seconds a wall waits for its place at most, and between two shoves

export type Set = { skills: { string }, ult: string, lead: string }
export type Kit = { sets: { Set } }
export type Input = {
	moveX: number, moveZ: number, faceX: number, faceZ: number,
	strike: boolean?, guard: boolean?, dash: boolean?, skill: number?, ult: boolean?,
	swap: number?, -- the set to switch to
}
export type Event = { [string]: any }
-- One use of a move. It outlives the move when a projectile is still flying.
type Cast = { set: number, landed: boolean, counted: boolean, told: { [number]: boolean }? } -- told: who was already reported "safe" from it
export type Fighter = {
	id: number, team: number,
	x: number, y: number, z: number, fx: number, fz: number, grounded: boolean,
	hp: number, energy: number, guard: number, ult: number,
	sets: { Set }, set: number, -- the set in use
	element: string, -- what the strikes are now: the set's lead element, then that of the last skill
	state: string, t: number, stunLeft: number, invuln: number, ultSafe: number,
	move: Moves.Move?, cast: Cast, hitsDone: number, struck: { [number]: boolean }, landed: boolean,
	chain: number, chainT: number, cds: { [string]: number },
	dashCd: number, swapCd: number, escapeCd: number,
	-- The combo this fighter is caught in, shared by everyone hitting them
	comboHits: number, comboTime: number, comboBy: number, comboIdle: number, comboDmg: number, comboSkills: { [string]: Cast },
	air: number, -- seconds in the air in this combo
	near: number?, -- how far ahead the move in use lands, when an enemy stands closer than its usual spot
	buffer: { kind: string, value: any, t: number }?, guardT: number, burnT: number,
	lastHurt: number, hurtBy: { [number]: number }, -- attacker -> seconds their hit still counts as an assist
	launchT: number, chased: boolean, chase: number?, slamBy: Moves.Move?, slamFrom: number, flung: number, splatted: boolean,
	cine: { move: Moves.Move, foe: number, n: number, scale: number }?,
	stats: { [string]: number }, landedBy: { [string]: number }, setsHit: { [number]: boolean }, -- skills landed per element; sets that landed one
	-- Bosses and story enemies only; nil on ordinary fighters
	size: number?, -- studs added to every reach check against it
	solid: boolean?, -- hits hurt it but never stun, move or hold it, and combo limits do not apply
	take: ((Fighter, Moves.Move) -> number)?, -- multiplier on damage it takes; 0 blocks the hit
	power: number?, -- multiplier on damage it deals
	maxHp: number?,
}

local function newFighter(id: number, team: number, sets: { Set }): Fighter
	return {
		id = id, team = team, x = 0, y = 0, z = 0, fx = 0, fz = 1, grounded = true,
		hp = K.HP, energy = K.ENERGY, guard = K.GUARD, ult = 0,
		sets = sets, set = 1, element = sets[1].lead,
		state = "idle", t = 0, stunLeft = 0, invuln = 0, ultSafe = 0,
		move = nil, cast = { set = 1, landed = false, counted = false }, hitsDone = 0, struck = {}, landed = false,
		chain = 0, chainT = 0, cds = {}, dashCd = 0, swapCd = 0, escapeCd = 0,
		comboHits = 0, comboTime = 0, comboBy = 0, comboIdle = 0, comboDmg = 0, comboSkills = {}, air = 0,
		buffer = nil, guardT = 0, burnT = 0, lastHurt = 99, hurtBy = {},
		launchT = 0, chased = false, chase = nil, slamBy = nil, slamFrom = 0, flung = 0, splatted = false, cine = nil,
		stats = { damage = 0, reactions = 0, swaps = 0, maxCombo = 0, perfect = 0, skillHits = 0, ultHits = 0, defended = 0, kos = 0, assists = 0, deaths = 0 },
		landedBy = {}, setsHit = {},
	}
end

export type Shot = { id: number, owner: number, move: Moves.Move, cast: Cast, x: number, y: number, z: number, dx: number, dz: number, left: number, back: boolean? }

function Fight.new(arena: Arena.Arena, rng: () -> number)
	return setmetatable({
		arena = arena, rng = rng, fighters = {} :: { Fighter }, shots = {} :: { Shot }, events = {} :: { Event }, nextShot = 1, time = 0, tick = 0,
		rising = {} :: { any }, -- walls waiting for someone to leave their place
		waiting = {} :: { Event }, stepping = false, -- events made between two steps are sent with the next one
		edge = arena.w * Arena.CELL / 2 - 4.5, brawl = false, past = nil :: ((number, number) -> (number?, number?, number?))?,
	}, Fight)
end
export type Fight = typeof(Fight.new(Arena.new(1, 1), math.random))

function Fight.add(self: Fight, team: number, kit: Kit): Fighter
	local f = newFighter(#self.fighters + 1, team, kit.sets)
	table.insert(self.fighters, f)
	return f
end

local function emit(self: Fight, e: Event) table.insert(if self.stepping then self.events else self.waiting, e) end

local KEPT = { stats = true, landedBy = true, setsHit = true }
function Fight.respawn(self: Fight, id: number, x: number, z: number, hp: number?)
	local f = self.fighters[id] :: any
	f.move, f.buffer, f.chase, f.slamBy, f.cine = nil, nil, nil, nil, nil
	for k, v in newFighter(id, f.team, f.sets) :: any do if not KEPT[k] then f[k] = v end end
	f.x, f.z, f.hp, f.invuln = x, z, hp or f.maxHp or K.HP, K.RESPAWN_SAFE
	emit(self, { type = "respawn", id = id, x = x, z = z })
end

local function norm(x: number, z: number): (number, number)
	local d = math.sqrt(x * x + z * z)
	if d < 1e-4 then return 0, 0 end
	return x / d, z / d
end

local function setState(f: Fighter, s: string)
	f.state = s
	f.t = 0
end

-- by: whose blow it is; nil = the fighter's own movement. pull: it draws the victim towards `by`.
local function impulse(self: Fight, f: Fighter, vx: number, vy: number, vz: number, set: boolean, by: Fighter?, pull: boolean?)
	emit(self, { type = "impulse", id = f.id, x = vx, y = vy, z = vz, set = set, from = if by then by.id else nil, pull = if pull then true else nil })
end

local function react(self: Fight, f: Fighter, m: Moves.Move, x: number, z: number)
	if not m.react then return end
	local counts = self.arena:apply(m.element, x, z, m.react.radius, m.react.power, f.fx, f.fz)
	local total = 0
	for name, n in counts do
		if name ~= "Dust" then total += n end
	end
	if total > 0 then
		f.stats.reactions += 1
		f.ult = math.min(K.ULT_MAX, f.ult + 2)
	end
	emit(self, { type = "reaction", id = f.id, element = m.element, x = x, z = z, radius = m.react.radius, counts = counts })
end

local function frontPoint(f: Fighter, m: Moves.Move): (number, number)
	local s = m.shape
	local d = if s.kind == "cone" or s.kind == "line" then s.range * 0.6 else s.range
	d = f.near or d
	return f.x + f.fx * d, f.z + f.fz * d
end

local function startMove(self: Fight, f: Fighter, m: Moves.Move)
	f.move = m
	f.cast = { set = f.set, landed = false, counted = false }
	f.hitsDone = 0
	f.struck = {}
	f.landed = false
	f.near = nil
	setState(f, "startup")
	if m.invulnerable then f.invuln = math.max(f.invuln, m.invulnerable) end
	emit(self, { type = "move", id = f.id, move = m.id, name = m.name, element = m.element, startup = m.startup, active = m.active, recovery = m.recovery, air = not f.grounded })
end

-- Where an attack looks for its target: where the attacker saw it, when the host knows.
local function seen(self: Fight, f: Fighter, o: Fighter): (number, number, number)
	if self.past then
		local x, y, z = self.past(f.id, o.id)
		if x and y and z then return x, y, z end
	end
	return o.x, o.y, o.z
end

-- Where a move that lands some way ahead comes down when an enemy stands closer than that (Moves.ahead).
local function nearer(self: Fight, f: Fighter, m: Moves.Move): number?
	if m.shape.kind ~= "sphere" or m.shape.range <= (m.shape.radius or 4) then return nil end
	local foes = {}
	for _, o in self.fighters do
		if o.team ~= f.team and o.state ~= "dead" then
			local x, _, z = seen(self, f, o)
			table.insert(foes, { x = x, z = z })
		end
	end
	return Moves.ahead(m, f.x, f.z, f.fx, f.fz, foes)
end

-- A wall never rises inside somebody. It shoves everybody in its place ahead to its far side and goes
-- up as one piece once they are out: slabs that stood already would catch whoever is still between them.
type Wall = { id: number, cells: { number }, fx: number, fz: number, left: number, again: number }
local WALL_HALF = Arena.CELL / 2 + WALL_ROOM
local function taken(self: Fight, o: Fighter, cell: number): boolean
	local x, z = self.arena:centre(cell)
	return o.state ~= "dead" and math.abs(o.x - x) < WALL_HALF and math.abs(o.z - z) < WALL_HALF
end
-- The speed that carries a fighter ahead past every slab in the way; 0 when no slab's place is taken.
local function clearWall(self: Fight, w: Wall?, o: Fighter): number
	if not w then return 0 end
	local far, inside = 0, false
	local reach = WALL_HALF * (math.abs(w.fx) + math.abs(w.fz))
	for _, i in w.cells do
		local x, z = self.arena:centre(i)
		local dx, dz = x - o.x, z - o.z
		if math.abs(dx * w.fz - dz * w.fx) < reach then far = math.max(far, dx * w.fx + dz * w.fz + reach + 0.5) end
		inside = inside or taken(self, o, i)
	end
	return if inside then far / PUSH_TIME else 0
end
-- The wall a fighter is raising right now, while it waits.
local function wallOf(self: Fight, f: Fighter): Wall?
	for _, w in self.rising do if w.id == f.id then return w end end
	return nil
end
local function shove(self: Fight, w: Wall)
	for _, o in self.fighters do
		if o.id == w.id or o.solid or o.invuln > 0 or o.state == "dead" or o.state == "held" or o.state == "cine" then continue end
		local v = clearWall(self, w, o)
		if v > 0 then impulse(self, o, w.fx * v, 0, w.fz * v, true, self.fighters[w.id]) end
	end
end
-- Puts the wall up, or returns false while somebody who can still leave stands in its place.
local function raise(self: Fight, w: Wall): boolean
	local up = {}
	for _, i in w.cells do
		local free = true
		for _, o in self.fighters do
			if taken(self, o, i) then
				if not o.solid and w.left > 0 then return false end
				free = false
			end
		end
		if free then table.insert(up, i) end
	end
	for _, i in up do self.arena:raiseWall(i) end
	emit(self, { type = "wall", id = w.id, cells = up })
	return true
end
local function runWalls(self: Fight, dt: number)
	for n = #self.rising, 1, -1 do
		local w = self.rising[n]
		w.left -= dt
		w.again -= dt
		if raise(self, w) then table.remove(self.rising, n)
		elseif w.again <= 0 then w.again = WALL_AGAIN; shove(self, w) end
	end
end

local function inShape(self: Fight, f: Fighter, m: Moves.Move, o: Fighter): boolean
	local s = m.shape
	local x, y, z = seen(self, f, o)
	local dx, dz = x - f.x, z - f.z
	local dy = math.abs(y - f.y)
	local slack = 1.5 + (o.size or 0)
	if s.kind == "cone" then
		local d = math.sqrt(dx * dx + dz * dz)
		if d > s.range + slack or dy > 8 then return false end
		if d < 2.5 + (o.size or 0) then return true end
		return (dx * f.fx + dz * f.fz) / d >= math.cos(math.rad(s.angle or 45))
	elseif s.kind == "sphere" then
		local ahead = f.near or s.range
		local cx, cz = dx - f.fx * ahead, dz - f.fz * ahead
		return dy <= 14 and math.sqrt(cx * cx + cz * cz) <= (s.radius or 4) + slack
	elseif s.kind == "line" then
		local along = dx * f.fx + dz * f.fz
		local side = math.abs(dx * f.fz - dz * f.fx)
		return along >= -1 and along <= s.range + slack and side <= (s.width or 3) + slack and dy <= 9
	end
	return false
end

local function endCombo(o: Fighter)
	o.comboHits, o.comboTime, o.comboBy, o.comboIdle = 0, 0, 0, 0
	o.comboDmg, o.comboSkills = 0, {}
	o.chased, o.splatted, o.launchT = false, false, 0
end

-- Damage shrinks as a combo grows, so nothing loops forever.
local function comboScale(o: Fighter): number
	return if o.solid then 1 else math.clamp(1 - 0.06 * (o.comboHits - 1), 0.3, 1)
end

-- One combo takes at most half of a full health bar, whatever it is made of.
local function capped(o: Fighter, dmg: number): number
	if o.solid then return dmg end
	local out = math.min(dmg, math.max(0, K.COMBO_DAMAGE_CAP / K.HP * (o.maxHp or K.HP) - o.comboDmg))
	if o.comboHits > 0 then o.comboDmg += out end
	return out
end

-- Damage from the ground and the arena edge. It weakens but never lands the knockout.
local function wear(o: Fighter, dmg: number) o.hp = math.max(math.min(o.hp, 1), o.hp - capped(o, dmg)) end

local function wound(f: Fighter, o: Fighter, raw: number): number
	local dmg = capped(o, raw)
	o.hp -= dmg
	o.lastHurt = 0
	o.hurtBy[f.id] = 10
	f.stats.damage += dmg
	f.stats.maxCombo = math.max(f.stats.maxCombo, o.comboHits)
	return dmg
end

local function gain(f: Fighter, amount: number)
	f.ult = math.min(K.ULT_MAX, f.ult + amount * (if f.hp < (f.maxHp or K.HP) * K.LOW_HP then K.LOW_HP_ULT else 1))
end

local function knockOut(self: Fight, f: Fighter, o: Fighter, move: string)
	o.hp = 0
	f.stats.kos += 1
	o.stats.deaths += 1
	for id, left in o.hurtBy do
		if left > 0 and id ~= f.id then self.fighters[id].stats.assists += 1 end
	end
	setState(o, "dead")
	emit(self, { type = "ko", id = o.id, from = f.id, move = move })
end

-- A landed ultimate: both fighters are held for the scene and nothing else can touch them.
local function startCine(self: Fight, f: Fighter, o: Fighter, m: Moves.Move, mul: number)
	local c = m.cine :: any
	f.stats.ultHits += 1
	f.cine = { move = m, foe = o.id, n = 0, scale = comboScale(o) * mul }
	f.move, f.buffer = nil, nil
	f.invuln = c.time + 0.4
	setState(f, "cine")
	impulse(self, f, 0, 0, 0, true)
	if not o.solid then
		o.move, o.buffer, o.cine = nil, nil, nil
		o.invuln = c.time + 0.4
		o.slamBy, o.flung = nil, 0
		setState(o, "held")
		impulse(self, o, 0, -40, 0, true, f) -- an airborne victim drops to the floor, then stays put
	end
	emit(self, { type = "cine", id = o.id, from = f.id, move = m.id, element = m.element, time = c.time, beats = c.beats })
end

local function runCine(self: Fight, f: Fighter)
	local s = f.cine
	if not s then setState(f, "idle"); return end
	local m, o = s.move, self.fighters[s.foe]
	local c = m.cine :: any
	while c.beats[s.n + 1] and f.t >= c.beats[s.n + 1] and o.state ~= "dead" do
		s.n += 1
		o.comboHits += 1
		o.comboIdle = 0
		local dmg = wound(f, o, math.min(m.damage / #c.beats * s.scale, o.hp - 0.01)) -- the knockout waits for the end of the scene
		emit(self, { type = "beat", id = o.id, from = f.id, move = m.id, n = s.n, of = #c.beats, damage = dmg, combo = o.comboHits })
	end
	if f.t < c.time then return end
	f.cine = nil
	f.invuln = 0.4
	setState(f, "idle")
	local dx, dz = norm(o.x - f.x, o.z - f.z)
	if dx == 0 and dz == 0 then dx, dz = f.fx, f.fz end
	emit(self, { type = "cineend", id = o.id, from = f.id, move = m.id })
	react(self, f, m, o.x, o.z)
	if o.state == "dead" then return end -- a solid enemy can fall to somebody else during the scene
	if not o.solid then
		o.invuln, o.ultSafe = 0, K.ULT_SAFE
		impulse(self, o, dx * m.push, m.lift, dz * m.push, true, f, m.push < 0)
	end
	if o.hp <= 0.02 then knockOut(self, f, o, m.id); return end
	if o.solid then return end
	o.stunLeft = 0.45
	o.flung = m.push
	setState(o, "knocked")
end

-- A hit that nothing stopped. dx, dz points from the blow to the one it lands on.
local function land(self: Fight, f: Fighter, o: Fighter, m: Moves.Move, dx: number, dz: number, mul: number, cast: Cast)
	if o.comboBy ~= f.id then
		-- A second attacker joins the same combo: no limit starts again.
		if o.comboHits > 0 and o.comboBy ~= 0 and self.brawl and K.BRAWL_ESCAPE_REFUND then o.escapeCd = 0 end
		o.comboBy = f.id
	end
	cast.landed = true
	if f.cast == cast then f.landed = true end
	if m.cine then startCine(self, f, o, m, mul); return end
	local again = false -- the same skill used a second time in one combo
	if m.cooldown > 0 then
		again = o.comboSkills[m.id] ~= nil and o.comboSkills[m.id] ~= cast
		o.comboSkills[m.id] = o.comboSkills[m.id] or cast
		if not cast.counted and Moves.ById[m.id] then
			cast.counted = true
			f.stats.skillHits += 1
			f.landedBy[m.element] = (f.landedBy[m.element] or 0) + 1
			f.setsHit[cast.set] = true
		end
	end
	o.comboHits += 1
	o.comboIdle = 0
	local dmg = wound(f, o, m.damage * comboScale(o) * mul)
	gain(f, dmg * 0.75)
	gain(o, dmg * 0.45)
	local up = o.y > 2 or not o.grounded
	local slam, launch = false, false
	local lift = if m.lift < 0 then m.lift else m.lift * math.max(0.5, 1 - 0.05 * (o.comboHits - 1))
	if m.float and up and not f.grounded then
		lift = m.float
		impulse(self, f, 0, m.float, 0, true)
	end
	if again then lift = math.min(lift, 0) end
	if not o.solid then
		o.move, o.buffer = nil, nil
		if m.knockdown then
			o.stunLeft = 0.45
			setState(o, "knocked")
		else
			o.stunLeft = m.stun * math.max(0.45, 1 - 0.045 * (o.comboHits - 1)) * (if again then K.REPEAT_STUN else 1)
			setState(o, "stun")
		end
		local push = if again then 0 else m.push
		local clear = if m.wall then clearWall(self, wallOf(self, f), o) else 0
		if clear > 0 and clear > push then dx, dz, push = f.fx, f.fz, clear end
		slam = m.slam == true and up
		o.slamBy, o.slamFrom = if slam then m else nil, f.id
		o.flung = math.abs(push)
		launch = not again and m.lift >= K.LAUNCH and o.state == "stun"
		if launch then o.launchT = 0.9 end
		impulse(self, o, dx * push, lift, dz * push, true, f, push < 0)
	end
	emit(self, { type = "hit", id = o.id, from = f.id, move = m.id, element = m.element, damage = dmg, combo = o.comboHits, heavy = m.damage >= 9 or m.knockdown == true, stun = o.stunLeft, lift = if o.solid then 0 else lift, down = o.state == "knocked", launch = launch, slam = slam, air = up })
	if m.react and m.react.at == "hit" and m.shape.kind ~= "proj" then react(self, f, m, o.x, o.z) end
	if o.hp <= 0 then knockOut(self, f, o, m.id) end
end

-- A defensive skill meets a blow. Returns nil when the blow goes through, or the share of damage left.
local function answer(self: Fight, f: Fighter, o: Fighter, m: Moves.Move, dx: number, dz: number): number?
	local stance = o.move :: Moves.Move
	local kind = stance.defend
	local shot = m.shape.kind == "proj"
	if m.breaksGuard and kind ~= "shell" then return nil end -- guard-breaking moves go through all three
	if kind == "deflect" and not (shot or m.travel or m.cooldown == 0) then return nil end -- ground and area skills too
	o.stats.defended += 1
	emit(self, { type = "defend", id = o.id, from = f.id, move = stance.id, kind = kind })
	if kind == "deflect" then
		if not shot and not f.solid then impulse(self, f, -dx * K.DEFLECT_PUSH, 0, -dz * K.DEFLECT_PUSH, true, o) end
		return 0
	end
	o.move = nil
	setState(o, "idle")
	if kind == "shell" then
		react(self, o, stance, o.x, o.z)
		return if m.breaksGuard then 0.5 else 0
	end
	local close = (f.x - o.x) ^ 2 + (f.z - o.z) ^ 2 < (10 + (f.size or 0)) ^ 2
	if close and not shot and f.invuln <= 0 and f.state ~= "dead" then land(self, o, f, stance, -dx, -dz, o.power or 1, o.cast) end
	return 0
end

-- A blow or a shot stopped by a raised wall.
local function strikeWall(self: Fight, f: Fighter, m: Moves.Move, wall: number)
	if self.arena:damageWall(wall, m.damage * 2) then
		emit(self, { type = "wallbreak", cell = wall })
	else
		emit(self, { type = "wallhit", cell = wall, from = f.id, move = m.id })
	end
end

-- One blow arriving. Returns "hit" | "blocked" | "perfect" | "deflect" | "miss".
local function hurt(self: Fight, f: Fighter, o: Fighter, m: Moves.Move, fromX: number, fromZ: number, cast: Cast): string
	if o.state ~= "dead" and o.state ~= "down" and o.invuln > 0 then
		local told = cast.told or {}
		cast.told = told
		if not told[o.id] then
			told[o.id] = true
			emit(self, { type = "safe", id = o.id, from = f.id, move = m.id })
		end
	end
	if o.state == "dead" or o.invuln > 0 or (m.cine and o.ultSafe > 0) then return "miss" end
	local dx, dz = norm(o.x - fromX, o.z - fromZ)
	if dx == 0 and dz == 0 then dx, dz = f.fx, f.fz end
	local mul = (f.power or 1) * (if o.take then o.take(f, m) else 1)
	if mul <= 0 then
		emit(self, { type = "blocked", id = o.id, from = f.id })
		return "blocked"
	end
	if o.state == "active" and o.move and o.move.defend then
		local kind = o.move.defend
		local left = answer(self, f, o, m, dx, dz)
		if left == 0 then return if kind == "deflect" then "deflect" else "blocked" end
		mul *= left or 1
	end
	-- Guard only works facing the attack.
	if o.state == "guard" and (o.fx * -dx + o.fz * -dz) > 0.2 then
		if o.guardT <= K.PERFECT then
			o.stats.perfect += 1
			o.energy = math.min(K.ENERGY, o.energy + K.PERFECT_ENERGY)
			gain(o, K.PERFECT_ULT)
			if m.shape.kind ~= "proj" and f.invuln <= 0 and not f.solid and f.state ~= "dead" then
				f.stunLeft = K.PERFECT_STAGGER
				f.move = nil
				setState(f, "stun")
			end
			emit(self, { type = "perfect", id = o.id, from = f.id })
			return "perfect"
		end
		o.guard -= m.damage * mul * (if m.breaksGuard then 10 else K.BLOCK_GUARD)
		o.hp = math.max(1, o.hp - m.damage * mul * K.BLOCK_CHIP)
		if o.guard <= 0 then
			o.guard = 0
			o.stunLeft = 1.1
			setState(o, "stun")
			emit(self, { type = "guardbreak", id = o.id, from = f.id })
		else
			local push = 16
			local clear = if m.wall then clearWall(self, wallOf(self, f), o) else 0
			if clear > 0 and clear > push then dx, dz, push = f.fx, f.fz, clear end
			impulse(self, o, dx * push, 0, dz * push, true, f)
			emit(self, { type = "blocked", id = o.id, from = f.id })
		end
		cast.landed = true
		if f.cast == cast then f.landed = true end
		return "blocked"
	end
	land(self, f, o, m, dx, dz, mul, cast)
	return "hit"
end

-- A blow from outside the fighter's own moves, such as a Guardian's attack pattern. x, z is where it comes from.
function Fight.hit(self: Fight, from: Fighter, target: Fighter, move: Moves.Move, x: number, z: number): string
	local got = hurt(self, from, target, move, x, z, { set = from.set, landed = false, counted = false })
	return if got == "deflect" then "blocked" else got
end

local function canAct(f: Fighter): boolean
	return f.state == "idle" or f.state == "guard"
end

local function trySwap(self: Fight, f: Fighter, n: number): boolean
	if n == f.set or f.swapCd > 0 or not f.sets[n] then return false end
	-- Switching after a landed hit cancels its recovery: the heart of long combos.
	local cancel = f.state == "recovery" and f.landed
	if not cancel and not canAct(f) then return false end
	local cost = if cancel then K.SWAP_CANCEL_COST else K.SWAP_COST
	if f.energy < cost then return false end
	f.energy -= cost
	f.set, f.element = n, f.sets[n].lead
	f.swapCd = K.SWAP_CD
	f.stats.swaps += 1
	if cancel then
		f.move = nil
		f.chain = 0
		setState(f, "idle")
	end
	emit(self, { type = "swap", id = f.id, element = f.element, set = n, cancel = cancel })
	return true
end

local function trySkill(self: Fight, f: Fighter, slot: number): boolean
	local id = f.sets[f.set].skills[slot]
	local base = id and Moves.ById[id]
	if not base or f.cds[id] or f.energy < base.energy then return false end
	-- A landed strike may cancel into a skill.
	if not (canAct(f) or (f.state == "recovery" and f.landed and f.move and f.move.cooldown == 0 and not f.move.ultimate)) then return false end
	f.energy -= base.energy
	f.cds[id] = base.cooldown
	f.chain = 0
	startMove(self, f, Moves.resolve(base, not f.grounded))
	if f.element ~= base.element then
		f.element = base.element
		emit(self, { type = "attune", id = f.id, element = f.element })
	end
	return true
end

local function tryStrike(self: Fight, f: Fighter): boolean
	if not canAct(f) then return false end
	f.chain = if f.chainT > 0 and f.chain < 4 then f.chain + 1 else 1
	startMove(self, f, Moves.resolve(Moves.Strikes[f.element][f.chain], not f.grounded))
	return true
end

local function tryUlt(self: Fight, f: Fighter): boolean
	local m = Moves.ById[f.sets[f.set].ult]
	if not m or f.ult < K.ULT_MAX or not f.grounded or not canAct(f) then return false end
	f.ult = 0
	startMove(self, f, m)
	return true
end

-- Dash after launching an enemy: fly up to them and keep the combo going in the air.
-- Once per combo, so it can never loop.
local function chaseTarget(self: Fight, f: Fighter): Fighter?
	if f.dashCd > 0 or not (canAct(f) or (f.state == "recovery" and f.landed)) then return nil end
	for _, o in self.fighters do
		if o.team ~= f.team and o.state == "stun" and o.comboBy == f.id and o.launchT > 0 and not o.chased
			and (o.x - f.x) ^ 2 + (o.z - f.z) ^ 2 <= K.CHASE_RANGE ^ 2 then return o end
	end
	return nil
end

local function startChase(self: Fight, f: Fighter, o: Fighter)
	local dx, dz = o.x - f.x, o.z - f.z
	local d = math.sqrt(dx * dx + dz * dz)
	local ux, uz = norm(dx, dz)
	local T, hang = K.CHASE_TIME, 42
	local gap = math.max(0, d - 3.5) / T
	-- Meet the enemy at the same height after T seconds.
	local rise = math.clamp((o.y - f.y) / T + hang, 30, 110)
	f.dashCd = K.DASH_CD
	f.invuln = math.max(f.invuln, K.DASH_IFRAMES)
	f.move, f.chase = nil, o.id
	f.chain, f.chainT = 1, K.CHAIN_WINDOW + T
	o.chased = true
	o.stunLeft = math.max(o.stunLeft, K.CHASE_STUN)
	setState(f, "dash")
	emit(self, { type = "chase", id = f.id, target = o.id, element = f.element, x = ux, z = uz, time = T })
	impulse(self, f, ux * gap, rise, uz * gap, true)
	impulse(self, o, 0, hang, 0, true)
end

local function tryDash(self: Fight, f: Fighter, i: Input): boolean
	local prey = chaseTarget(self, f)
	if prey then startChase(self, f, prey); return true end
	local dx, dz = norm(i.moveX, i.moveZ)
	if dx == 0 and dz == 0 then dx, dz = f.fx, f.fz end
	if f.state == "stun" or f.state == "knocked" then
		if f.escapeCd > 0 then return false end
		f.escapeCd = K.ESCAPE_CD
		f.invuln = 0.55
		f.stunLeft = 0
		endCombo(f)
		emit(self, { type = "escape", id = f.id })
	elseif canAct(f) then
		if f.dashCd > 0 then return false end
		f.dashCd = K.DASH_CD
		f.invuln = math.max(f.invuln, K.DASH_IFRAMES)
		emit(self, { type = "dash", id = f.id, x = dx, z = dz, element = f.element })
	else
		return false
	end
	setState(f, "dash")
	impulse(self, f, dx * K.DASH_SPEED, 0, dz * K.DASH_SPEED, true)
	return true
end

local function perform(self: Fight, f: Fighter, kind: string, value: any, i: Input): boolean
	if kind == "swap" then return trySwap(self, f, value) end
	if kind == "skill" then return trySkill(self, f, value) end
	if kind == "strike" then return tryStrike(self, f) end
	if kind == "ult" then return tryUlt(self, f) end
	return tryDash(self, f, i)
end

local function act(self: Fight, f: Fighter, i: Input)
	if f.state == "dead" then return end
	if f.state == "idle" or f.state == "guard" or f.state == "startup" then
		local x, z = norm(i.faceX, i.faceZ)
		if x ~= 0 or z ~= 0 then f.fx, f.fz = x, z end
	end
	-- Presses that arrive slightly early are remembered, so inputs never feel dropped.
	local want: { { any } } = {}
	if i.swap then table.insert(want, { "swap", i.swap }) end
	if i.dash then table.insert(want, { "dash", true }) end
	if i.ult then table.insert(want, { "ult", true }) end
	if i.skill then table.insert(want, { "skill", i.skill }) end
	if i.strike then table.insert(want, { "strike", true }) end
	if #want == 0 and f.buffer then
		if self.time - f.buffer.t > K.BUFFER then
			f.buffer = nil
		elseif perform(self, f, f.buffer.kind, f.buffer.value, i) then
			f.buffer = nil
		end
	end
	for _, w in want do
		if perform(self, f, w[1], w[2], i) then
			f.buffer = nil
		else
			f.buffer = { kind = w[1], value = w[2], t = self.time }
		end
	end
	if i.guard and f.state == "idle" and f.guard > 5 then
		setState(f, "guard")
		f.guardT = 0
	elseif not i.guard and f.state == "guard" then
		setState(f, "idle")
	end
end

-- A big skill that touched nobody leaves its user open for a moment.
local function rest(f: Fighter, m: Moves.Move): number
	local big = m.cooldown > 0 and m.damage * (m.hits or 1) >= K.MISS_RECOVERY_FROM
	return if big and not f.landed then math.max(K.MISS_RECOVERY, m.recovery) else m.recovery
end

local function runMove(self: Fight, f: Fighter, dt: number)
	local m = f.move
	if not m then setState(f, "idle"); return end
	if f.state == "startup" and f.t >= m.startup then
		setState(f, "active")
		f.near = nearer(self, f, m)
		if m.travel or m.rise then
			impulse(self, f, f.fx * (m.travel or 0), m.rise or 0, f.fz * (m.travel or 0), true)
		end
		if m.wall then
			local w: Wall = { id = f.id, cells = self.arena:wallCells(f.x + f.fx * 7, f.z + f.fz * 7, f.fx, f.fz), fx = f.fx, fz = f.fz, left = WALL_WAIT, again = WALL_AGAIN }
			if not raise(self, w) then
				table.insert(self.rising, w)
				shove(self, w)
			end
		end
		if m.react then
			if m.react.at == "front" then
				local x, z = frontPoint(f, m)
				react(self, f, m, x, z)
			elseif m.react.at == "self" then
				react(self, f, m, f.x, f.z)
			end
		end
		if m.shape.kind == "proj" then
			local s: Shot = { id = self.nextShot, owner = f.id, move = m, cast = f.cast, x = f.x + f.fx * 3, y = f.y, z = f.z + f.fz * 3, dx = f.fx, dz = f.fz, left = m.shape.range }
			self.nextShot += 1
			table.insert(self.shots, s)
			emit(self, { type = "shot", shot = s.id, id = f.id, move = m.id, element = m.element, x = s.x, y = s.y, z = s.z, dx = s.dx, dz = s.dz, speed = m.shape.speed })
		end
	end
	if f.state == "active" then
		if m.shape.kind ~= "proj" then
			local hits = m.hits or 1
			local due = math.min(hits, math.floor(f.t / (m.active / hits)) + 1)
			if due > f.hitsDone then
				f.hitsDone = due
				f.struck = {}
			end
			local targets = self.fighters
			if m.cine then -- a scene takes one enemy: the nearest
				targets = table.clone(targets)
				table.sort(targets, function(a, b) return (a.x - f.x) ^ 2 + (a.z - f.z) ^ 2 < (b.x - f.x) ^ 2 + (b.z - f.z) ^ 2 end)
			end
			for _, o in targets do
				if o.team ~= f.team and not f.struck[o.id] and inShape(self, f, m, o) then
					local wall = if m.wall then nil else self.arena:wallBetween(f.x, f.z, o.x, o.z) -- a rising wall hits, it does not block itself
					f.struck[o.id] = true
					if wall and not m.breaksGuard then
						strikeWall(self, f, m, wall)
					else
						hurt(self, f, o, m, f.x, f.z, f.cast)
					end
					if f.move ~= m then return end -- staggered by a perfect guard, countered, or in a scene
				end
			end
		end
		if m.react and m.react.at == "path" and m.shape.kind ~= "proj" and f.t == 0 then react(self, f, m, f.x, f.z) end
		if f.t >= m.active then
			if m.react and m.react.at == "path" and m.shape.kind ~= "proj" then react(self, f, m, f.x, f.z) end
			setState(f, "recovery")
		end
	elseif f.state == "recovery" and f.t >= rest(f, m) then
		f.move = nil
		f.chainT = if m.cooldown == 0 and not m.ultimate and f.chain < 4 then K.CHAIN_WINDOW else 0
		setState(f, "idle")
	end
end

local function runShots(self: Fight, dt: number)
	for n = #self.shots, 1, -1 do
		local s = self.shots[n]
		local f = self.fighters[s.owner]
		local dist = math.min(s.left, (s.move.shape.speed or 80) * dt)
		local nx, nz = s.x + s.dx * dist, s.z + s.dz * dist
		local done, back = false, false
		local wall = self.arena:wallBetween(s.x, s.z, nx, nz)
		if wall then
			strikeWall(self, f, s.move, wall)
			done = true
		end
		if not done then
			for _, o in self.fighters do
				if o.team ~= f.team and o.state ~= "dead" and o.invuln <= 0 then
					local ox, oy, oz = seen(self, f, o)
					local ax, az = ox - s.x, oz - s.z
					local along = math.clamp(ax * s.dx + az * s.dz, 0, dist)
					local ex, ez = ax - s.dx * along, az - s.dz * along
					if math.sqrt(ex * ex + ez * ez) <= (s.move.shape.radius or 3) + 1.2 + (o.size or 0) and math.abs(oy - s.y) < 10.5 then
						if hurt(self, f, o, s.move, s.x - s.dx, s.z - s.dz, s.cast) == "deflect" and not s.back then
							s.owner, s.dx, s.dz, s.left, s.back = o.id, -s.dx, -s.dz, 60, true
							s.cast = { set = o.set, landed = false, counted = true }
							s.x, s.z = o.x + s.dx * 3, o.z + s.dz * 3
							emit(self, { type = "shotback", shot = s.id, id = o.id, dx = s.dx, dz = s.dz })
							back = true
							break
						end
						nx, nz = o.x, o.z
						done = true
						break
					end
				end
			end
		end
		if back then continue end
		s.x, s.z = nx, nz
		s.left -= dist
		if s.move.react and s.move.react.at == "path" then
			self.arena:apply(s.move.element, nx, nz, 3, s.move.react.power * 0.5, s.dx, s.dz)
		end
		if done or s.left <= 0 then
			if s.move.react and s.move.react.at == "hit" then react(self, f, s.move, nx, nz) end
			emit(self, { type = "shotend", shot = s.id, x = nx, z = nz, hit = done })
			table.remove(self.shots, n)
		end
	end
end

-- Hard landings: slams crater the ground, and a fighter thrown at the arena edge smacks into it.
local function runCrash(self: Fight, f: Fighter)
	if f.state ~= "knocked" and f.state ~= "stun" then f.slamBy, f.flung = nil, 0; return end
	local by = self.fighters[f.slamFrom]
	if f.slamBy and f.grounded and f.t > 0.04 then
		local m = f.slamBy
		f.slamBy, f.stunLeft = nil, 0
		local counts = self.arena:apply(m.element, f.x, f.z, 7, 1, by.fx, by.fz)
		emit(self, { type = "slam", id = f.id, from = by.id, element = m.element, x = f.x, z = f.z, radius = 7, counts = counts })
	end
	local ax, az = math.abs(f.x), math.abs(f.z)
	if f.flung >= K.SPLAT_SPEED and not f.splatted and f.t > 0.04 and math.max(ax, az, (ax + az) * 0.7071) >= self.edge then
		f.flung, f.splatted = 0, true
		local ux, uz = norm(-f.x, -f.z)
		wear(f, K.SPLAT_DAMAGE)
		impulse(self, f, ux * 14, 22, uz * 14, true, f)
		emit(self, { type = "splat", id = f.id, x = f.x, z = f.z, damage = K.SPLAT_DAMAGE })
	end
end

local function cool(v: number, dt: number): number return math.max(0, v - dt) end

function Fight.step(self: Fight, dt: number, inputs: { [number]: Input }): { Event }
	self.events, self.waiting, self.stepping = self.waiting, {}, true
	self.time += dt
	self.tick += 1
	self.arena:step(dt, self.rng)
	-- Whoever is handled first wins a tie, so the order alternates.
	local order = self.fighters
	if K.TAKE_TURNS and self.tick % 2 == 0 then
		order = {}
		for n = #self.fighters, 1, -1 do table.insert(order, self.fighters[n]) end
	end
	for _, f in order do
		if f.state == "dead" then continue end
		f.t += dt
		f.invuln = cool(f.invuln, dt)
		f.dashCd = cool(f.dashCd, dt)
		f.swapCd = cool(f.swapCd, dt)
		f.escapeCd = cool(f.escapeCd, dt)
		f.ultSafe = cool(f.ultSafe, dt)
		f.chainT = cool(f.chainT, dt)
		f.launchT = cool(f.launchT, dt)
		for id, v in f.cds do
			f.cds[id] = if v > dt then v - dt else nil
		end
		f.lastHurt += dt
		for id, v in f.hurtBy do f.hurtBy[id] = if v > dt then v - dt else nil end
		if self.brawl and f.lastHurt > K.BRAWL_HEAL_AFTER then f.hp = math.min(f.maxHp or K.HP, f.hp + K.BRAWL_HEAL * dt) end
		f.air = if f.grounded or f.comboHits == 0 then 0 else f.air + dt
		if f.state == "guard" then
			f.guardT += dt
		else
			f.guard = math.min(K.GUARD, f.guard + K.GUARD_REGEN * dt)
			f.energy = math.min(K.ENERGY, f.energy + K.ENERGY_REGEN * dt)
		end
		runCrash(self, f)
		if f.comboHits > 0 and f.state ~= "held" then
			f.comboTime += dt
			if f.state == "stun" or f.state == "knocked" or f.state == "down" then f.comboIdle = 0 else f.comboIdle += dt end
			if f.comboIdle > K.COMBO_DROP then
				endCombo(f)
			elseif f.comboTime >= K.COMBO_MAX_TIME and not f.solid then
				-- Time is up: nothing more lands, and a fighter who is still held falls and gets up.
				f.invuln = math.max(f.invuln, 0.1)
				if f.state == "stun" then
					f.stunLeft = 0
					setState(f, "knocked")
				end
			end
		end
		if f.state == "stun" then
			f.stunLeft -= dt
			if f.stunLeft <= 0 and f.grounded then setState(f, "idle") end
			if f.stunLeft <= -0.6 then setState(f, "idle") end
		elseif f.state == "knocked" then
			f.stunLeft -= dt
			if f.stunLeft <= 0 and (f.grounded or f.t > 2) then setState(f, "down"); f.invuln = math.max(f.invuln, K.DOWN_TIME); emit(self, { type = "down", id = f.id }) end
		elseif f.state == "down" and f.t >= K.DOWN_TIME then
			f.invuln = math.max(f.invuln, K.WAKE_IFRAMES)
			endCombo(f)
			setState(f, "idle")
			emit(self, { type = "rise", id = f.id })
		elseif f.state == "dash" and f.t >= K.DASH_TIME then
			local o = f.chase and self.fighters[f.chase]
			if o and o.state == "stun" then -- both hang for a moment, face to face
				impulse(self, f, 0, 26, 0, true)
				impulse(self, o, 0, 26, 0, true)
			end
			f.chase = nil
			setState(f, "idle")
		end
		if f.grounded then
			local e = self.arena:effectOn(f.x, f.z)
			if e.burn > 0 and f.invuln <= 0 then
				wear(f, e.burn * dt)
				f.burnT = 0.3
			end
		end
		f.burnT = cool(f.burnT, dt)
		local i = inputs[f.id]
		if i then act(self, f, i) end
	end
	for _, f in order do
		if f.state == "startup" or f.state == "active" or f.state == "recovery" then runMove(self, f, dt) end
	end
	for _, f in self.fighters do if f.state == "cine" then runCine(self, f) end end
	runWalls(self, dt)
	runShots(self, dt)
	self.stepping = false
	return self.events
end

-- Ground speed multiplier for the host's movement controller.
function Fight.speed(self: Fight, f: Fighter): number
	if f.state == "guard" then return 0.35 end
	if f.state == "startup" or f.state == "recovery" then return 0.3 end
	if f.state ~= "idle" then return 0 end
	return if f.grounded then self.arena:effectOn(f.x, f.z).speed else 1
end

-- Gravity multiplier for the host: a fighter kept in the air falls faster and faster.
function Fight.gravity(self: Fight, f: Fighter): number return 1 + K.FALL_FASTER * math.max(0, f.air - K.FALL_AFTER) end

function Fight.result(self: Fight): number?
	local alive: { [number]: boolean } = {}
	local n, last = 0, 0
	for _, f in self.fighters do
		if f.state ~= "dead" and not alive[f.team] then
			alive[f.team] = true
			n += 1
			last = f.team
		end
	end
	return if n <= 1 then last else nil
end

return Fight
