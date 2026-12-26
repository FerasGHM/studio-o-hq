--!strict
-- SIMULATION COPY of src/shared/Fight.luau with the rules of plan/fight.md added
-- (sets, 6/s energy, defensive skills, combo rules, ultimate protection, many fighters).
-- The game itself does not use this file.
-- Combat rules. Pure logic with no Roblox APIs: the host feeds in positions and
-- inputs, calls step(), then plays the returned events (velocity, effects, sound).
local Moves = require("./moves")
local Arena = require("../src/shared/Arena")
local R = require("./config").fight

local Fight = {}
Fight.__index = Fight

Fight.K = {
	HP = 120, ENERGY = 100, ENERGY_REGEN = R.ENERGY_REGEN, GUARD = 60, GUARD_REGEN = 14,
	SWAP_COST = 8, SWAP_CANCEL_COST = 16, SWAP_CD = 0.35,
	DASH_CD = 1.6, DASH_SPEED = 72, DASH_TIME = 0.22, DASH_IFRAMES = 0.18,
	ESCAPE_CD = 16, PERFECT = R.PERFECT_WINDOW, CHAIN_WINDOW = 0.55, BUFFER = 0.18,
	COMBO_MAX_TIME = 6.5, COMBO_DROP = 0.55, DOWN_TIME = 0.7, WAKE_IFRAMES = 0.5,
	ULT_MAX = 100, SKILL_SLOTS = 3,
	LAUNCH = 44, CHASE_RANGE = 34, CHASE_TIME = 0.2, CHASE_STUN = 0.85, FALL = 196,
	EDGE = 55.5, SPLAT_SPEED = 30, SPLAT_DAMAGE = 5,
}
local K = Fight.K

export type Input = {
	moveX: number, moveZ: number, faceX: number, faceZ: number,
	strike: boolean?, guard: boolean?, dash: boolean?, skill: number?, ult: boolean?, swap: number?,
}
export type Event = { [string]: any }
export type Set = { skills: { string }, ult: string, lead: string }
export type Fighter = {
	id: number, team: number,
	x: number, y: number, z: number, fx: number, fz: number, grounded: boolean,
	hp: number, energy: number, guard: number, ult: number,
	element: string, sets: { Set }, set: number, lastHurt: number, ultSafe: number, brawl: boolean, hurtBy: { [number]: number },
	comboDmg: number, comboSkills: { [string]: number }, cast: number, air: number, by: { [string]: any },
	state: string, t: number, stunLeft: number, invuln: number,
	move: Moves.Move?, hitsDone: number, struck: { [number]: boolean }, landed: boolean,
	chain: number, chainT: number, cds: { [string]: number },
	dashCd: number, swapCd: number, escapeCd: number,
	comboHits: number, comboTime: number, comboBy: number, comboIdle: number,
	buffer: { kind: string, value: any, t: number }?, guardT: number, burnT: number,
	launchT: number, chased: boolean, chase: number?, slamBy: Moves.Move?, slamFrom: number, flung: number, splatted: boolean,
	cine: { move: Moves.Move, foe: number, n: number, scale: number }?,
	stats: { [string]: number },
}

local function newFighter(id: number, team: number, sets: { Set }): Fighter
	return {
		id = id, team = team, x = 0, y = 0, z = 0, fx = 0, fz = 1, grounded = true,
		hp = K.HP, energy = K.ENERGY, guard = K.GUARD, ult = 0,
		element = sets[1].lead, sets = sets, set = 1, lastHurt = 99, ultSafe = 0, brawl = false, hurtBy = {},
		comboDmg = 0, comboSkills = {}, cast = 0, air = 0, by = {},
		state = "idle", t = 0, stunLeft = 0, invuln = 0,
		move = nil, hitsDone = 0, struck = {}, landed = false,
		chain = 0, chainT = 0, cds = {}, dashCd = 0, swapCd = 0, escapeCd = 0,
		comboHits = 0, comboTime = 0, comboBy = 0, comboIdle = 0,
		buffer = nil, guardT = 0, burnT = 0,
		launchT = 0, chased = false, chase = nil, slamBy = nil, slamFrom = 0, flung = 0, splatted = false, cine = nil,
		stats = { damage = 0, reactions = 0, swaps = 0, maxCombo = 0, perfect = 0, skills = 0, skillHits = 0, defended = 0, escapes = 0, energy = 0, starved = 0, low = 0, waiting = 0, ults = 0, ultHits = 0, maxComboDmg = 0, maxComboTime = 0, locked = 0, guardbreaks = 0, blocked = 0, kos = 0, deaths = 0, assists = 0 },
	}
end

export type Shot = { id: number, owner: number, move: Moves.Move, x: number, y: number, z: number, dx: number, dz: number, left: number, back: boolean? }

function Fight.new(arena: Arena.Arena, rng: () -> number)
	return setmetatable({
		tick = 0,
		arena = arena, rng = rng, edge = K.EDGE, fighters = {} :: { Fighter }, shots = {} :: { Shot }, events = {} :: { Event }, nextShot = 1, time = 0,
	}, Fight)
end
export type Fight = typeof(Fight.new(Arena.new(1, 1), math.random))

function Fight.add(self: Fight, team: number, sets: { Set }): Fighter
	local f = newFighter(#self.fighters + 1, team, sets)
	table.insert(self.fighters, f)
	return f
end

local function emit(self: Fight, e: Event) table.insert(self.events, e) end

local function norm(x: number, z: number): (number, number)
	local d = math.sqrt(x * x + z * z)
	if d < 1e-4 then return 0, 0 end
	return x / d, z / d
end

local function setState(f: Fighter, s: string)
	f.state = s
	f.t = 0
end

local function impulse(self: Fight, f: Fighter, vx: number, vy: number, vz: number, set: boolean)
	emit(self, { type = "impulse", id = f.id, x = vx, y = vy, z = vz, set = set })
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
	return f.x + f.fx * d, f.z + f.fz * d
end

local function tally(f: Fighter, id: string): any
	local b = f.by[id]
	if not b then b = { casts = 0, hits = 0, dmg = 0 }; f.by[id] = b end
	return b
end

local function startMove(self: Fight, f: Fighter, m: Moves.Move)
	f.cast += 1
	tally(f, m.id).casts += 1
	f.move = m
	f.hitsDone = 0
	f.struck = {}
	f.landed = false
	setState(f, "startup")
	if m.invulnerable then f.invuln = math.max(f.invuln, m.invulnerable) end
	emit(self, { type = "move", id = f.id, move = m.id, name = m.name, element = m.element, startup = m.startup, active = m.active, recovery = m.recovery, air = not f.grounded })
end

local function inShape(f: Fighter, m: Moves.Move, o: Fighter): boolean
	local s = m.shape
	local dx, dz = o.x - f.x, o.z - f.z
	local dy = math.abs(o.y - f.y)
	if s.kind == "cone" then
		local d = math.sqrt(dx * dx + dz * dz)
		if d > s.range + 1.5 or dy > 8 then return false end
		if d < 2.5 then return true end
		return (dx * f.fx + dz * f.fz) / d >= math.cos(math.rad(s.angle or 45))
	elseif s.kind == "sphere" then
		local cx, cz = dx - f.fx * s.range, dz - f.fz * s.range
		return dy <= 14 and math.sqrt(cx * cx + cz * cz) <= (s.radius or 4) + 1.5
	elseif s.kind == "line" then
		local along = dx * f.fx + dz * f.fz
		local side = math.abs(dx * f.fz - dz * f.fx)
		return along >= -1 and along <= s.range + 1.5 and side <= (s.width or 3) + 1.5 and dy <= 9
	end
	return false
end

local function endCombo(o: Fighter)
	o.comboHits, o.comboTime, o.comboBy, o.comboIdle = 0, 0, 0, 0
	o.chased, o.splatted, o.launchT = false, false, 0
	o.comboDmg, o.comboSkills = 0, {}
end

-- Damage shrinks as a combo grows, so nothing loops forever.
local function comboScale(o: Fighter): number return math.max(0.3, 1 - 0.06 * (o.comboHits - 1)) end

local function wound(f: Fighter, o: Fighter, raw: number, id: string): number
	local dmg = math.min(raw, math.max(0, R.COMBO_DAMAGE_CAP - o.comboDmg)) -- the ceiling of one combo
	o.comboDmg += dmg
	o.lastHurt = 0
	o.hurtBy[f.id] = 10
	tally(f, id).dmg += dmg
	f.stats.maxComboDmg = math.max(f.stats.maxComboDmg, o.comboDmg)
	o.hp -= dmg
	f.stats.damage += dmg
	f.stats.maxCombo = math.max(f.stats.maxCombo, o.comboHits)
	return dmg
end

local function gain(f: Fighter, amount: number)
	f.ult = math.min(K.ULT_MAX, f.ult + amount * (if f.hp < K.HP * R.LOW_HP then R.LOW_HP_ULT else 1))
end

local function knockOut(self: Fight, f: Fighter, o: Fighter, move: string)
	o.hp = 0
	f.stats.kos += 1
	;(o :: any).diedAt = self.time
	o.stats.deaths += 1
	for id, left in o.hurtBy do if left > 0 and id ~= f.id then self.fighters[id].stats.assists += 1 end end
	setState(o, "dead")
	emit(self, { type = "ko", id = o.id, from = f.id, move = move })
end

-- A landed ultimate: both fighters are held for the scene and nothing else can touch them.
local function startCine(self: Fight, f: Fighter, o: Fighter, m: Moves.Move, mul: number)
	local c = m.cine :: any
	f.stats.ultHits += 1
	tally(f, m.id).hits += 1
	f.cine = { move = m, foe = o.id, n = 0, scale = comboScale(o) * mul }
	f.move, f.buffer, o.move, o.buffer = nil, nil, nil, nil
	f.invuln, o.invuln = c.time + 0.4, c.time + 0.4
	o.slamBy, o.flung = nil, 0
	setState(f, "cine")
	setState(o, "held")
	impulse(self, f, 0, 0, 0, true)
	impulse(self, o, 0, -40, 0, true) -- an airborne victim drops to the floor, then stays put
	emit(self, { type = "cine", id = o.id, from = f.id, move = m.id, element = m.element, time = c.time, beats = c.beats })
end

local function runCine(self: Fight, f: Fighter)
	local s = f.cine
	if not s then setState(f, "idle"); return end
	local m, o = s.move, self.fighters[s.foe]
	local c = m.cine :: any
	while c.beats[s.n + 1] and f.t >= c.beats[s.n + 1] do
		s.n += 1
		local dmg = m.damage / #c.beats * s.scale
		o.comboHits += 1
		wound(f, o, math.min(dmg, o.hp - 0.01), m.id) -- the knockout waits for the end of the scene
		emit(self, { type = "beat", id = o.id, from = f.id, move = m.id, n = s.n, of = #c.beats, damage = dmg, combo = o.comboHits })
	end
	if f.t < c.time then return end
	f.cine = nil
	f.invuln, o.invuln = 0.4, 0
	o.ultSafe = R.ULT_SAFE
	setState(f, "idle")
	local dx, dz = norm(o.x - f.x, o.z - f.z)
	if dx == 0 and dz == 0 then dx, dz = f.fx, f.fz end
	emit(self, { type = "cineend", id = o.id, from = f.id, move = m.id })
	impulse(self, o, dx * m.push, m.lift, dz * m.push, true)
	react(self, f, m, o.x, o.z)
	if o.hp <= 0.02 then knockOut(self, f, o, m.id); return end
	o.stunLeft = 0.45
	o.flung = m.push
	setState(o, "knocked")
end

local function hurt(self: Fight, f: Fighter, o: Fighter, m: Moves.Move, fromX: number, fromZ: number): string?
	if o.state == "dead" or o.invuln > 0 then return end
	if m.cine and o.ultSafe > 0 then return end
	local dx, dz = norm(o.x - fromX, o.z - fromZ)
	if dx == 0 and dz == 0 then dx, dz = f.fx, f.fz end
	-- Defensive skills. Guard-breaking moves go through all of them; Tide Shell still halves the damage.
	local mul = 1
	local stance = if o.state == "active" and o.move then o.move.defend else nil
	if stance then
		if m.breaksGuard then
			if stance == "shell" then mul = 0.5; o.move = nil; setState(o, "idle"); o.stats.defended += 1 end
		elseif stance == "shell" then
			o.move = nil; setState(o, "idle"); o.stats.defended += 1
			tally(o, "TideShell").hits += 1
			f.landed = false
			return
		elseif stance == "counter" then
			local id = (o.move :: any).id
			o.move = nil; setState(o, "idle"); o.stats.defended += 1
			tally(o, id).hits += 1
			if (f.x - o.x) ^ 2 + (f.z - o.z) ^ 2 < 10 ^ 2 and m.shape.kind ~= "proj" and f.invuln <= 0 then
				if f.comboBy ~= o.id then endCombo(f); f.comboBy = o.id end
				f.comboHits += 1
				wound(o, f, 8 * comboScale(f), id)
				f.move = nil; f.stunLeft = 0.45; setState(f, "knocked")
				impulse(self, f, -dx * 30, 16, -dz * 30, true)
				if f.hp <= 0 then knockOut(self, o, f, id) end
			end
			return
		elseif stance == "deflect" and (m.shape.kind == "proj" or m.travel or m.cooldown == 0) then
			o.stats.defended += 1
			tally(o, "Deflect").hits += 1
			if m.shape.kind ~= "proj" then impulse(self, f, -dx * R.DEFLECT_PUSH, 0, -dz * R.DEFLECT_PUSH, true) end
			return "deflect"
		end
	end
	-- Guard only works facing the attack.
	if o.state == "guard" and (o.fx * -dx + o.fz * -dz) > 0.2 then
		if o.guardT <= K.PERFECT then
			o.stats.perfect += 1
			o.energy = math.min(K.ENERGY, o.energy + R.PERFECT_ENERGY)
			gain(o, R.PERFECT_ULT)
			if m.shape.kind ~= "proj" and f.invuln <= 0 then
				f.stunLeft = R.PERFECT_STAGGER
				f.move = nil
				setState(f, "stun")
			end
			emit(self, { type = "perfect", id = o.id, from = f.id })
			return
		end
		o.guard -= m.damage * (if m.breaksGuard then 10 else R.BLOCK_GUARD)
		o.hp = math.max(1, o.hp - m.damage * R.BLOCK_CHIP)
		if o.guard <= 0 then
			o.guard = 0
			o.stunLeft = 1.1
			f.stats.guardbreaks += 1
			setState(o, "stun")
			emit(self, { type = "guardbreak", id = o.id, from = f.id })
		else
			impulse(self, o, dx * 16, 0, dz * 16, true)
			o.stats.blocked += 1
			emit(self, { type = "blocked", id = o.id, from = f.id })
		end
		f.landed = true
		return
	end
	if o.comboBy ~= f.id then
		if o.comboBy ~= 0 and o.comboHits > 0 and o.brawl and R.BRAWL_ESCAPE_REFUND then o.escapeCd = 0 end
		if not R.SHARED_COMBO or o.comboHits == 0 then endCombo(o) end
		o.comboBy = f.id
	end
	if m.cine then startCine(self, f, o, m, mul); return end
	local again = false
	if m.cooldown > 0 then
		local seen = o.comboSkills[m.id]
		again = seen ~= nil and seen ~= f.cast
		if not again then o.comboSkills[m.id] = f.cast end
	end
	o.comboHits += 1
	o.comboIdle = 0
	local dmg = wound(f, o, m.damage * comboScale(o) * mul, m.id)
	if not f.landed and m.cooldown > 0 then f.stats.skillHits += 1 end
	tally(f, m.id).hits += 1
	f.landed = true
	gain(f, dmg * 0.75)
	gain(o, dmg * 0.45)
	o.move = nil
	o.buffer = nil
	local spent = o.comboTime >= K.COMBO_MAX_TIME
	if m.knockdown or spent then
		o.stunLeft = 0.45
		setState(o, "knocked")
	else
		o.stunLeft = m.stun * math.max(0.45, 1 - 0.045 * (o.comboHits - 1)) * (if again then R.REPEAT_STUN else 1)
		setState(o, "stun")
	end
	if spent then o.invuln = 1.8 end
	local up = o.y > 2 or not o.grounded
	local slam = m.slam == true and up
	local lift = if m.lift < 0 then m.lift else m.lift * math.max(0.5, 1 - 0.05 * (o.comboHits - 1))
	if m.float and up and not f.grounded then
		lift = m.float
		impulse(self, f, 0, m.float, 0, true)
	end
	o.slamBy, o.slamFrom = if slam then m else nil, f.id
	local push = if again then 0 else m.push
	if again then lift = math.min(lift, 0) end
	o.flung = math.abs(push)
	local launch = not again and m.lift >= K.LAUNCH and o.state == "stun"
	if launch then o.launchT = 0.9 end
	impulse(self, o, dx * push, lift, dz * push, true)
	emit(self, { type = "hit", id = o.id, from = f.id, move = m.id, element = m.element, damage = dmg, combo = o.comboHits, heavy = m.damage >= 9 or m.knockdown == true, stun = o.stunLeft, lift = lift, down = o.state == "knocked", launch = launch, slam = slam, air = up })
	if m.react and m.react.at == "hit" and m.shape.kind ~= "proj" then react(self, f, m, o.x, o.z) end
	if o.hp <= 0 then
		knockOut(self, f, o, m.id)
	end
end

local function canAct(f: Fighter): boolean
	return f.state == "idle" or f.state == "guard"
end

local function trySwap(self: Fight, f: Fighter, e: number): boolean
	if e == f.set or f.swapCd > 0 or not f.sets[e] then return false end
	-- Swapping after a landed hit cancels its recovery: the heart of long combos.
	local cancel = f.state == "recovery" and f.landed
	if not cancel and not canAct(f) then return false end
	local cost = if cancel then K.SWAP_CANCEL_COST else K.SWAP_COST
	if f.energy < cost and not R.ENERGY_FREE then f.stats.starved += 1; return false end
	f.energy = math.max(0, f.energy - cost)
	f.set, f.element = e, f.sets[e].lead
	f.stats.energy += cost
	f.swapCd = K.SWAP_CD
	f.stats.swaps += 1
	if cancel then
		f.move = nil
		f.chain = 0
		setState(f, "idle")
	end
	emit(self, { type = "swap", id = f.id, element = e, cancel = cancel })
	return true
end

local function trySkill(self: Fight, f: Fighter, slot: number): boolean
	local id = f.sets[f.set].skills[slot]
	local base = id and Moves.ById[id]
	if not base or f.cds[id] then return false end
	if f.energy < base.energy and not R.ENERGY_FREE then f.stats.starved += 1; return false end
	-- A landed strike may cancel into a skill.
	if not (canAct(f) or (f.state == "recovery" and f.landed and f.move and f.move.cooldown == 0 and not f.move.ultimate)) then return false end
	f.energy = math.max(0, f.energy - base.energy)
	f.stats.energy += base.energy
	f.stats.skills += 1
	f.element = base.element
	f.cds[id] = base.cooldown
	f.chain = 0
	startMove(self, f, Moves.resolve(base, not f.grounded))
	return true
end

local function tryStrike(self: Fight, f: Fighter): boolean
	if not canAct(f) then return false end
	f.chain = if f.chainT > 0 and f.chain < 4 then f.chain + 1 else 1
	startMove(self, f, Moves.resolve(Moves.Strikes[f.element][f.chain], not f.grounded))
	return true
end

local function tryUlt(self: Fight, f: Fighter): boolean
	if f.ult < K.ULT_MAX or not f.grounded or not canAct(f) then return false end
	f.ult = 0
	f.stats.ults += 1
	startMove(self, f, Moves.ById[f.sets[f.set].ult])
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
		f.stats.escapes += 1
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

local function runMove(self: Fight, f: Fighter, dt: number)
	local m = f.move
	if not m then setState(f, "idle"); return end
	if f.state == "startup" and f.t >= m.startup then
		setState(f, "active")
		if m.travel or m.rise then
			impulse(self, f, f.fx * (m.travel or 0), m.rise or 0, f.fz * (m.travel or 0), true)
		end
		if m.wall then
			local cells = self.arena:raiseWall(f.x + f.fx * 7, f.z + f.fz * 7, f.fx, f.fz)
			emit(self, { type = "wall", id = f.id, cells = cells })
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
			local s: Shot = { id = self.nextShot, owner = f.id, move = m, x = f.x + f.fx * 3, y = f.y, z = f.z + f.fz * 3, dx = f.fx, dz = f.fz, left = m.shape.range }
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
			for _, o in self.fighters do
				if o.team ~= f.team and not f.struck[o.id] and inShape(f, m, o) then
					local wall = if m.wall then nil else self.arena:wallBetween(f.x, f.z, o.x, o.z) -- a rising wall hits, it does not block itself
					f.struck[o.id] = true
					if wall and not m.breaksGuard then
						if self.arena:damageWall(wall, m.damage * 2) then emit(self, { type = "wallbreak", cell = wall }) end
					else
						hurt(self, f, o, m, f.x, f.z)
					end
					if f.move ~= m then return end -- perfect guard staggered us
				end
			end
		end
		if m.react and m.react.at == "path" and m.shape.kind ~= "proj" and f.t == 0 then react(self, f, m, f.x, f.z) end
		if f.t >= m.active then
			if m.react and m.react.at == "path" and m.shape.kind ~= "proj" then react(self, f, m, f.x, f.z) end
			setState(f, "recovery")
		end
	elseif f.state == "recovery" and f.t >= (if m.cooldown > 0 and not f.landed and m.damage * (m.hits or 1) >= 10 then math.max(R.MISS_RECOVERY, m.recovery) else m.recovery) then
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
			if self.arena:damageWall(wall, s.move.damage * 2) then emit(self, { type = "wallbreak", cell = wall }) end
			done = true
		end
		if not done then
			for _, o in self.fighters do
				if o.team ~= f.team and o.state ~= "dead" and o.invuln <= 0 then
					local ax, az = o.x - s.x, o.z - s.z
					local along = math.clamp(ax * s.dx + az * s.dz, 0, dist)
					local ex, ez = ax - s.dx * along, az - s.dz * along
					if math.sqrt(ex * ex + ez * ez) <= (s.move.shape.radius or 3) + 1.2 and math.abs(o.y - s.y) < 10.5 then
						if hurt(self, f, o, s.move, s.x - s.dx, s.z - s.dz) == "deflect" and not s.back then
							s.owner, s.dx, s.dz, s.left, s.back = o.id, -s.dx, -s.dz, 60, true
							s.x, s.z = o.x + s.dx * 3, o.z + s.dz * 3
							dist, back = 0, true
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
		f.hp = math.max(1, f.hp - K.SPLAT_DAMAGE)
		impulse(self, f, ux * 14, 22, uz * 14, true)
		emit(self, { type = "splat", id = f.id, x = f.x, z = f.z, damage = K.SPLAT_DAMAGE })
	end
end

local function cool(v: number, dt: number): number return math.max(0, v - dt) end

function Fight.step(self: Fight, dt: number, inputs: { [number]: Input }): { Event }
	self.events = {}
	self.time += dt
	self.arena:step(dt, self.rng)
	-- The game always handles fighter 1 first, which wins them ties (53% of even fights). Taking turns removes that.
	self.tick = (self.tick or 0) + 1
	local order = self.fighters
	if R.TAKE_TURNS and self.tick % 2 == 0 then
		order = {}
		for i = #self.fighters, 1, -1 do table.insert(order, self.fighters[i]) end
	end
	for _, f in order do
		if f.state == "dead" then continue end
		f.t += dt
		f.invuln = cool(f.invuln, dt)
		f.dashCd = cool(f.dashCd, dt)
		f.swapCd = cool(f.swapCd, dt)
		f.escapeCd = cool(f.escapeCd, dt)
		f.ultSafe = cool(f.ultSafe, dt)
		f.lastHurt += dt
		if f.energy < 16 then f.stats.low += dt end
		do -- waiting: a skill is off cooldown but none can be paid for
			local ready, paid = false, false
			for _, id in f.sets[f.set].skills do
				if not f.cds[id] then ready = true; if f.energy >= Moves.ById[id].energy then paid = true end end
			end
			if ready and not paid then f.stats.waiting += dt end
		end
		for id, v in f.hurtBy do f.hurtBy[id] = cool(v, dt) end
		if f.brawl and f.lastHurt > 6 then f.hp = math.min(K.HP, f.hp + 4 * dt) end -- the plan says "slowly"; 4 a second after 6 s is assumed
		f.air = if f.grounded or f.comboHits == 0 then 0 else f.air + dt
		if f.state == "stun" or f.state == "knocked" or f.state == "down" or f.state == "held" then f.stats.locked += dt end
		f.stats.maxComboTime = math.max(f.stats.maxComboTime, f.comboTime)
		f.chainT = cool(f.chainT, dt)
		f.launchT = cool(f.launchT, dt)
		for id, v in f.cds do
			f.cds[id] = if v > dt then v - dt else nil
		end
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
			if f.comboIdle > K.COMBO_DROP then endCombo(f) end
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
				f.hp = math.max(1, f.hp - e.burn * dt) -- fire weakens but never steals the KO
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
	runShots(self, dt)
	return self.events
end

-- Ground speed multiplier for the host's movement controller.
function Fight.speed(self: Fight, f: Fighter): number
	if f.state == "guard" then return 0.35 end
	if f.state == "startup" or f.state == "recovery" then return 0.3 end
	if f.state ~= "idle" then return 0 end
	return if f.grounded then self.arena:effectOn(f.x, f.z).speed else 1
end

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
