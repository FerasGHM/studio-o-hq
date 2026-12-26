--!strict
-- Bot opponent. It only produces the same inputs a player can, and it sees the
-- fight late, by a human reaction time.
local Moves = require("./Moves")
local Fight = require("./Fight")
local Brain = {}
Brain.__index = Brain

-- react: seconds of delay. guard/escape/swap/combo: chance of taking the good option.
Brain.Levels = {
	{ name = "Novice", react = 0.55, guard = 0.12, combo = 0.25, swap = 0.05, escape = 0.1, rest = 0.9, arena = 0 },
	{ name = "Fighter", react = 0.42, guard = 0.3, combo = 0.5, swap = 0.25, escape = 0.35, rest = 0.5, arena = 0.3 },
	{ name = "Veteran", react = 0.32, guard = 0.48, combo = 0.75, swap = 0.55, escape = 0.6, rest = 0.25, arena = 0.6 },
	{ name = "Master", react = 0.25, guard = 0.62, combo = 0.95, swap = 0.9, escape = 0.85, rest = 0.08, arena = 1 },
}

-- The first opponent anyone meets: slow, rarely guards, leaves long pauses.
Brain.Gentle = { name = "Novice", react = 0.7, guard = 0.03, combo = 0.08, swap = 0, escape = 0, rest = 3, arena = 0, plain = true }

type Seen = { t: number, x: number, y: number, z: number, state: string, move: any, invuln: number }

function Brain.new(level: number, rng: () -> number)
	return setmetatable({
		p = Brain.Levels[level], level = level, rng = rng, seen = {} :: { Seen }, time = 0, think = 0, rest = 0.6,
		plan = "approach", side = 1, guardUntil = 0, judged = nil :: any, escapeFor = 0, escapeSaid = false, press = 0, drill = nil :: string?,
	}, Brain)
end
export type Brain = typeof(Brain.new(1, math.random))

function Brain.input(self: Brain, fight: Fight.Fight, me: Fight.Fighter, foe: Fight.Fighter, dt: number): Fight.Input
	self.time += dt
	local p, rng = self.p, self.rng
	table.insert(self.seen, { t = self.time, x = foe.x, y = foe.y, z = foe.z, state = foe.state, move = foe.move, invuln = foe.invuln })
	while #self.seen > 1 and self.seen[2].t <= self.time - p.react do table.remove(self.seen, 1) end
	local s = self.seen[1]
	local dx, dz = s.x - me.x, s.z - me.z
	local d = math.max(0.01, math.sqrt(dx * dx + dz * dz))
	local ux, uz = dx / d, dz / d
	local out: Fight.Input = { moveX = 0, moveZ = 0, faceX = ux, faceZ = uz }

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
		-- One decision per combo, once it is clearly a combo.
		if me.comboHits >= 3 and not self.escapeSaid then
			self.escapeSaid = true
			self.escapeFor = if rng() < p.escape then self.time + p.react else math.huge
		end
		if self.escapeSaid and self.time >= self.escapeFor and me.escapeCd <= 0 then
			out.dash, out.moveX, out.moveZ = true, -ux, -uz
		end
		return out
	end
	self.escapeSaid = false

	-- Defend against attacks it has had time to see.
	if s.move and s.state == "startup" and self.judged ~= s.move and d < s.move.shape.range + (s.move.travel or 0) * 0.2 + 5 then
		self.judged = s.move
		if rng() < p.guard then
			if s.move.breaksGuard and me.dashCd <= 0 then
				out.dash, out.moveX, out.moveZ = true, -uz * self.side, ux * self.side
				return out
			end
			self.guardUntil = self.time + s.move.startup + s.move.active + 0.1
		end
	elseif not s.move then
		self.judged = nil
	end
	if self.time < self.guardUntil and (me.state == "idle" or me.state == "guard") then
		out.guard = true
		return out
	end

	self.press -= dt
	local hitting = me.landed and (me.state == "recovery" or me.chainT > 0)
	if hitting and self.press <= 0 then
		-- Combo decisions, at human pressing speed.
		self.press = 0.12 + rng() * 0.08
		if rng() < p.combo then
			-- Follow a launched enemy into the air.
			if s.state == "stun" and s.y > 2 and me.dashCd <= 0 and foe.launchT > 0 and not foe.chased and rng() < p.combo then out.dash = true; return out end
			if me.ult >= Fight.K.ULT_MAX and me.state == "idle" and me.grounded then out.ult = true; return out end
			if me.state == "recovery" and me.chain >= 3 and rng() < p.swap and me.energy > 40 and #me.elements > 1 then
				local e = me.elements[math.floor(rng() * #me.elements) + 1]
				if e ~= me.element then out.swap = e; return out end
			end
			if me.chain >= 3 then
				local slots = me.loadout[me.element]
				-- The last strike in the air is a slam; keep it more often than not.
				if not me.grounded and rng() < 0.7 then out.strike = true; return out end
				local k = math.floor(rng() * #slots) + 1
				if not me.cds[slots[k]] then out.skill = k; return out end
			end
			out.strike = true
			return out
		end
	end
	if me.state ~= "idle" then return out end

	-- Neutral: pick a plan a few times a second.
	self.think -= dt
	self.rest -= dt
	if self.think <= 0 then
		self.think = 0.3 + rng() * 0.4
		if rng() < 0.2 then self.side = -self.side end
		self.plan = if s.state == "down" or s.invuln > 0.2 then "wait" elseif self.rest > 0 then "circle" else "approach"
		if self.plan == "approach" and rng() < p.arena then
			-- Prefer an element that reacts with the ground under the enemy.
			local c = fight.arena:at(s.x, s.z)
			local e: string? = nil
			if c then
				if c.fire > 0.1 then e = "Air" elseif c.wet > 0.4 then e = "Earth" elseif c.fuel > 0.5 then e = "Fire" end
			end
			if e and e ~= me.element and me.energy > 60 and table.find(me.elements, e) then out.swap = e; return out end
		end
	end
	local want = if self.plan == "approach" or (p :: any).plain then 5 else 16 -- a sparring partner stays within reach
	local toward = if d > want + 2 then 1 elseif d < want - 2 then -1 else 0
	local strafe = if self.plan == "approach" then 0.15 else 0.8
	out.moveX = ux * toward - uz * self.side * strafe
	out.moveZ = uz * toward + ux * self.side * strafe
	-- Step out of fire.
	if fight.arena:effectOn(me.x, me.z).burn > 0 and self.plan ~= "approach" then
		local l = math.max(0.01, math.sqrt(me.x ^ 2 + me.z ^ 2))
		out.moveX -= me.x / l
		out.moveZ -= me.z / l
	end

	if self.plan == "approach" and self.press <= 0 then
		self.press = 0.15 + rng() * 0.15
		if d < 7.5 then
			self.rest = p.rest * (0.6 + rng())
			if me.ult >= Fight.K.ULT_MAX and s.state ~= "guard" and rng() < 0.4 then out.ult = true
			elseif not (p :: any).plain and (s.state == "guard" or rng() < 0.2) then
				for k, id in me.loadout[me.element] do
					local m = Moves.ById[id]
					if not me.cds[id] and (m.breaksGuard or s.state ~= "guard") and m.shape.range + (m.shape.radius or 0) >= d then out.skill = k; return out end
				end
				out.strike = s.state ~= "guard"
			else
				out.strike = true
			end
		elseif not (p :: any).plain and rng() < 0.45 then
			for k, id in me.loadout[me.element] do
				local m = Moves.ById[id]
				local reach = m.shape.range + (m.shape.radius or 0) + (m.travel or 0) * m.active
				if not me.cds[id] and d <= reach and d > 6 and rng() < 0.6 then out.skill = k; return out end
			end
			if d > 16 and d < 32 and me.dashCd <= 0 then out.dash, out.moveX, out.moveZ = true, ux, uz end
		end
	end
	return out
end

return Brain
