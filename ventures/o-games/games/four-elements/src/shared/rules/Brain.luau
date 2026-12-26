--!strict
-- Bot opponent, 8 levels. It only produces the same inputs a player can, and it sees the fight
-- late, by a human reaction time. It is the player the balance was simulated with, so a change
-- here also changes what tests/rules/balance.py measures.
--   local b = Brain.new(level, rng, style?)
--   b:input(fight, me, foe?, dt)   once per step. Without a foe it picks its own; b.foe is the id.
--   b.p = Brain.Gentle             a first opponent
--   b.drill = "stand" | "jab"      a lesson partner
local Moves = require("./Moves")
local Fight = require("./Fight")
local Brain = {}
Brain.__index = Brain

-- dodge: how often it tries to avoid an ultimate it has seen coming
local ANCHORS = { -- the four levels of the first test version; the eight are spread between them
	{ react = 0.55, guard = 0.12, combo = 0.25, swap = 0.05, escape = 0.1, rest = 0.9, dodge = 0.03 },
	{ react = 0.42, guard = 0.3, combo = 0.5, swap = 0.25, escape = 0.35, rest = 0.5, dodge = 0.22 },
	{ react = 0.32, guard = 0.48, combo = 0.75, swap = 0.55, escape = 0.6, rest = 0.25, dodge = 0.45 },
	{ react = 0.25, guard = 0.62, combo = 0.95, swap = 0.9, escape = 0.85, rest = 0.08, dodge = 0.68 },
}
local function level(l: number): any
	local x = math.clamp((l - 1) / 7 * 3, 0, 3)
	local i = math.min(2, math.floor(x))
	local t, out = x - i, {}
	for k, v in ANCHORS[i + 1] do out[k] = v + ((ANCHORS[i + 2] :: any)[k] - v) * t end
	return out
end
Brain.Levels = {}
for l, name in { "Novice", "Learner", "Fighter", "Skilled", "Veteran", "Expert", "Master", "Grandmaster" } do
	Brain.Levels[l] = level(l)
	Brain.Levels[l].name = name
end
-- The first opponent anyone meets: slow, rarely guards, only strikes, leaves long pauses.
Brain.Gentle = { name = "Novice", react = 0.7, guard = 0.03, combo = 0.08, swap = 0, escape = 0, rest = 3, dodge = 0, plain = true }

-- Style changes habits, not ability.
Brain.Styles = {
	balanced = { guard = 1, rest = 1, near = 5, far = 0.45, neutral = 0.2 },
	rusher = { guard = 0.6, rest = 0.3, near = 4, far = 0.7, neutral = 0.3 },
	turtle = { guard = 1.5, rest = 2, near = 9, far = 0.4, neutral = 0.2 },
	sniper = { guard = 1, rest = 1.2, near = 24, far = 0.9, neutral = 0.3 },
	striker = { guard = 1, rest = 0.6, near = 4, far = 0.05, neutral = 0.03 }, -- hardly uses skills
}

type Snap = { x: number, y: number, z: number, state: string, move: any, t: number, invuln: number, hp: number }
type Past = { at: number, rows: { { Snap } } }
-- One record of the past per fight, shared by its bots; each looks back by its own reaction time.
local pasts: { [any]: Past } = setmetatable({}, { __mode = "k" }) :: any
local LONGEST = 80
local function remember(fight: any): { { Snap } }
	local past = pasts[fight]
	if not past then
		past = { at = -1, rows = {} }
		pasts[fight] = past
	end
	if past.at ~= fight.time then
		past.at = fight.time
		local row = {}
		for i, f in fight.fighters do
			row[i] = { x = f.x, y = f.y, z = f.z, state = f.state, move = f.move, t = f.t, invuln = f.invuln, hp = f.hp }
		end
		table.insert(past.rows, row)
		if #past.rows > LONGEST then table.remove(past.rows, 1) end
	end
	return past.rows
end

function Brain.new(level: number, rng: () -> number, style: string?)
	local p: any = Brain.Levels[level]
	return setmetatable({
		level = level, drill = nil :: string?,
		p = p, s = (Brain.Styles :: any)[style or "balanced"], rng = rng, time = 0, think = 0, rest = 0.6 * rng(), plan = "approach",
		side = if rng() < 0.5 then 1 else -1, guardUntil = 0, judged = {} :: any, escapeFor = 0, escapeSaid = false, press = 0, brace = 0.5, punish = 0, openSeen = nil :: string?, hurtNow = false, wasHurt = false, gx = 0, gz = 1, retarget = 0, foe = nil :: number?,
		dodge = nil :: { at: number, block: boolean, vx: number, vz: number, over: number }?,
	}, Brain)
end
export type Brain = typeof(Brain.new(1, math.random))

local function reach(m: any): number
	if m.shape.kind == "proj" then return m.shape.range end
	return m.shape.range + (m.shape.radius or 0) + (m.travel or 0) * m.active
end

-- Moves that land at a distance (Geyser, Pillar, most ultimates) miss someone standing right in front.
local function near(m: any): number
	return if m.shape.kind == "sphere" then math.max(0, m.shape.range - (m.shape.radius or 0) - 1) else 0
end

-- A usable skill in one set, picked at random among those that fit.
local function pick(self: any, me: any, set: number, d: number, test: (any) -> boolean, spare: number): number?
	local n, out = 0, nil
	for k, id in me.sets[set].skills do
		local m = Moves.ById[id]
		if not m.defend and not me.cds[id] and me.energy >= m.energy + spare and d <= reach(m) and d >= near(m) and test(m) then
			n += 1
			if self.rng() * n < 1 then out = k end
		end
	end
	return out
end

-- Plans to dash through an ultimate as it lands, or to raise the guard, which it breaks unless the
-- guard went up at the last moment. Better levels time the dash better.
function Brain.evade(self: any, w: Snap, ax: number, az: number, ad: number)
	local m, p, rng = w.move, self.p, self.rng
	local lands = self.time - p.react - w.t + m.startup
	if m.travel then lands += math.max(0, ad - m.shape.range - (m.shape.radius or 0)) / m.travel end
	local off = (rng() + rng() - 1) * p.react * 0.4
	local block = rng() < 0.3
	self.dodge = {
		at = if block then self.time + rng() * 0.35 else lands - 0.09 + off, over = lands + m.active, block = block,
		vx = ax / math.max(ad, 0.01), vz = az / math.max(ad, 0.01),
	}
end

function Brain.input(self: any, fight: any, me: any, chosen: any?, dt: number): any
	self.time += dt
	local p, st, rng = self.p, self.s, self.rng
	local rows = remember(fight)
	local row = rows[math.max(1, #rows - math.floor(p.react * 60 + 0.5))]
	if chosen then self.foe, self.retarget = chosen.id, 1 end
	self.retarget -= dt
	local cur = self.foe and fight.fighters[self.foe]
	if not chosen and (self.retarget <= 0 or not cur or cur.state == "dead") then
		self.retarget = 0.6
		local best, bd = nil, 1e9
		for i, o in fight.fighters do
			if o.team ~= me.team and o.state ~= "dead" then
				local s = row[i] or o
				local v = math.sqrt((s.x - me.x) ^ 2 + (s.z - me.z) ^ 2) + s.hp * 0.06 * p.combo + (if s.state == "held" then 30 else 0) - (if i == self.foe then 6 else 0)
				if v < bd then best, bd = i, v end
			end
		end
		self.foe = best
	end
	local out: any = { moveX = 0, moveZ = 0, faceX = 0, faceZ = 0 }
	if not self.foe then return out end
	local foe = fight.fighters[self.foe]
	local s = row[self.foe] or foe
	local dx, dz = s.x - me.x, s.z - me.z
	local d = math.max(0.01, math.sqrt(dx * dx + dz * dz))
	local ux, uz = dx / d, dz / d
	out.faceX, out.faceZ = ux, uz

	if self.drill then
		-- Lesson partner: waits near the middle, or walks up and throws one slow, regular strike.
		if me.state ~= "idle" then return out end
		if self.drill == "jab" then
			self.press -= dt
			if d > 5.5 then out.moveX, out.moveZ = ux * 0.7, uz * 0.7
			elseif self.press <= 0 then self.press = 1.8; out.strike = true end
		else
			self.press = 1
			local far = math.sqrt(me.x ^ 2 + me.z ^ 2)
			if far > 20 then out.moveX, out.moveZ = -me.x / far * 0.7, -me.z / far * 0.7 end
		end
		return out
	end

	if me.state == "stun" or me.state == "knocked" then
		self.hurtNow = true
		if me.comboHits >= 3 and not self.escapeSaid then
			self.escapeSaid = true
			self.escapeFor = if rng() < p.escape then self.time + p.react else math.huge
		end
		if self.escapeSaid and self.time >= self.escapeFor and me.escapeCd <= 0 then out.dash, out.moveX, out.moveZ = true, -ux, -uz end
		return out
	end
	if self.escapeSaid or self.hurtNow then self.wasHurt = true end
	self.escapeSaid, self.hurtNow = false, false
	if me.state == "dead" or me.state == "held" or me.state == "cine" then return out end

	-- Defend against any attack it has had time to see.
	for i, o in fight.fighters do
		if o.team == me.team then continue end
		local w = row[i]
		if not w or not w.move then self.judged[i] = nil; continue end
		if w.state ~= "startup" or self.judged[i] == w.move or w.move.defend then continue end
		local ax, az = w.x - me.x, w.z - me.z
		local ad = math.sqrt(ax * ax + az * az)
		if ad > w.move.shape.range + (w.move.shape.radius or 0) + (w.move.travel or 0) * 0.2 + 3 then continue end
		self.judged[i] = w.move
		if w.move.ultimate then
			if me.ultSafe <= 0 and rng() < p.dodge then self:evade(w, ax, az, ad) end
			continue
		end
		if rng() < math.min(0.92, p.guard * st.guard) then
			local vx, vz = ax / math.max(ad, 0.01), az / math.max(ad, 0.01)
			if w.move.breaksGuard then
				if me.dashCd <= 0 then out.dash, out.moveX, out.moveZ = true, -vz * self.side, vx * self.side; return out end
				continue
			end
			if rng() < 0.4 and (me.state == "idle" or me.state == "guard") then
				for k, id in me.sets[me.set].skills do
					local m = Moves.ById[id]
					if (m.defend or m.wall) and not me.cds[id] and me.energy >= m.energy then out.skill = k; return out end
				end
			end
			self.guardUntil = self.time + w.move.startup + w.move.active + 0.1
			self.gx, self.gz = vx, vz
		end
	end
	local e = self.dodge
	if e then
		if self.time > e.over then self.dodge = nil
		elseif me.state == "idle" or me.state == "guard" then
			-- Waits for the right moment, facing the attacker and doing nothing else.
			out.faceX, out.faceZ = e.vx, e.vz
			if self.time < e.at then return out end
			if e.block or me.dashCd > 0 then out.guard = true; return out end
			self.dodge = nil
			out.dash, out.moveX, out.moveZ = true, -e.vz * self.side, e.vx * self.side
			return out
		end
	end
	if self.time < self.guardUntil and (me.state == "idle" or me.state == "guard") then
		out.guard = true
		out.faceX, out.faceZ = self.gx, self.gz
		return out
	end

	-- Strikes start faster than anyone can react (0.10 to 0.18 s), so people guard ahead of time:
	-- when an opponent steps in, and right after getting out of a combo.
	if self.wasHurt then
		self.wasHurt = false
		if rng() < p.guard * st.guard then self.guardUntil = self.time + 0.25 + rng() * 0.35; self.gx, self.gz = ux, uz end
	end
	self.brace -= dt
	if self.brace <= 0 and self.punish <= 0 and me.state == "idle" and d < 9 and s.state ~= "stun" and s.state ~= "knocked" and s.state ~= "down" and s.state ~= "guard" then
		self.brace = 0.5 + rng() * 0.5
		if rng() < p.guard * st.guard * 0.55 then
			if rng() < 0.4 then
				for k, id in me.sets[me.set].skills do
					local m = Moves.ById[id]
					if m.defend and not me.cds[id] and me.energy >= m.energy then out.skill = k; return out end
				end
			end
			self.guardUntil = self.time + 0.25 + rng() * 0.45
			self.gx, self.gz = ux, uz
		end
	end

	self.press -= dt
	local other = if #me.sets > 1 then (me.set % #me.sets) + 1 else nil
	local hitting = me.landed and (me.state == "recovery" or me.chainT > 0)
	if hitting and self.press <= 0 then
		self.press = 0.12 + rng() * 0.08
		if rng() < p.combo then
			local free = foe.state ~= "stun" -- the target is no longer held
			if s.state == "stun" and s.y > 2 and me.dashCd <= 0 and foe.launchT > 0 and not foe.chased and rng() < p.combo then out.dash = true; return out end
			local ult = Moves.ById[me.sets[me.set].ult]
			if ult and me.ult >= Fight.K.ULT_MAX and me.state == "idle" and me.grounded and d <= reach(ult) and d >= near(ult) and (not free or rng() > p.combo) then out.ult = true; return out end
			local afterSkill = me.state == "recovery" and me.move and me.move.cooldown > 0
			local fits = function(m: any): boolean return rng() > p.combo or m.startup < foe.stunLeft + 0.1 end
			if me.chain >= 2 or afterSkill then
				if not me.grounded and rng() < 0.5 then out.strike = true; return out end
				local k = if afterSkill then nil else pick(self, me, me.set, d, fits, 0)
				if k and (me.chain >= 3 or rng() < 0.4) then out.skill = k; return out end
				if other and me.swapCd <= 0 and me.energy >= 34 and rng() < p.swap and (me.chain >= 3 or afterSkill) and pick(self, me, other, d, fits, 16) then out.swap = other; return out end
			end
			if not afterSkill then out.strike = true end
			return out
		end
	end
	if me.state ~= "idle" then return out end

	self.think -= dt
	self.rest -= dt
	-- An opponent caught open (staggered by a perfect guard, or recovering from a miss) is an invitation, whatever the style.
	if d < 12 and (s.state == "stun" or s.state == "recovery") and self.openSeen ~= s.state then
		self.openSeen = s.state
		if rng() < p.combo then self.rest, self.think, self.plan, self.press, self.punish = 0, 0.5, "approach", 0, 0.5 end
	elseif s.state ~= "stun" and s.state ~= "recovery" then self.openSeen = nil end
	self.punish -= dt
	if self.think <= 0 then
		self.think = 0.3 + rng() * 0.4
		if rng() < 0.2 then self.side = -self.side end
		self.plan = if s.state == "down" or s.invuln > 0.2 then "wait" elseif self.rest > 0 then "circle" else "approach"
	end
	local want = if self.punish > 0 then 4 elseif self.plan == "approach" then st.near elseif p.plain then 5 else math.max(16, st.near) -- a sparring partner stays within reach
	local toward = if d > want + 2 then 1 elseif d < want - 2 then -1 else 0
	local strafe = if self.plan == "approach" then 0.15 else 0.8
	out.moveX = ux * toward - uz * self.side * strafe
	out.moveZ = uz * toward + ux * self.side * strafe
	if fight.arena:effectOn(me.x, me.z).burn > 0 and self.plan ~= "approach" then
		local l = math.max(0.01, math.sqrt(me.x ^ 2 + me.z ^ 2))
		out.moveX -= me.x / l
		out.moveZ -= me.z / l
	end

	if self.plan == "approach" and self.press <= 0 then
		self.press = 0.15 + rng() * 0.15
		local ult = Moves.ById[me.sets[me.set].ult]
		local open = s.state == "recovery" or s.state == "stun"
		if ult and not p.plain and me.ult >= Fight.K.ULT_MAX and d <= reach(ult) * 0.9 and d >= near(ult) and s.state ~= "guard" and (open or rng() < 0.4 * (1 - 0.7 * p.combo)) then out.ult = true; self.rest = p.rest * st.rest; return out end
		local guarded = s.state == "guard"
		local use = function(m: any): boolean
			if guarded then return m.breaksGuard == true end
			return if d < 7.5 then true else reach(m) > 7 and rng() < 0.7
		end
		if d < 7.5 then
			self.rest = p.rest * st.rest * (0.6 + rng())
			if not p.plain and (guarded or rng() < st.neutral) then
				local k = pick(self, me, me.set, d, use, 0)
				if k then out.skill = k; return out end
				if guarded and other and me.swapCd <= 0 and rng() < p.swap and pick(self, me, other, d, use, 8) then out.swap = other; self.press = 0.1; return out end
				if guarded and rng() > p.guard then out.strike = true end -- weaker players hit the guard anyway
			else
				out.strike = true
			end
		elseif not p.plain and rng() < st.far then
			local k = pick(self, me, me.set, d, use, 0)
			if k then out.skill = k; self.rest = p.rest * st.rest * rng(); return out end
			if other and me.swapCd <= 0 and me.energy > 40 and rng() < p.swap * 0.5 and pick(self, me, other, d, use, 8) then out.swap = other; return out end
			if d > 16 and d < 32 and me.dashCd <= 0 and st.near < 10 then out.dash, out.moveX, out.moveZ = true, ux, uz end
		end
	end
	return out
end
return Brain
