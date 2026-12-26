--!strict
-- TEMPORARY. Gives today's Fight what bosses need: hit(), size, solid, take, power, maxHp, edge and
-- respawn(). Stream 1 is adding the same names to rules/Fight.luau; once `Fight.hit` exists there,
-- Compat.on does nothing and this file is deleted.
local Fight = require("../rules/Fight")
local Compat = {}
local K = Fight.K

local function event(fight: any, e: any) table.insert(fight.events, e) end
local function hit(self: any, f: any, o: any, m: any, x: number, z: number): string
	if o.state == "dead" or o.invuln > 0 then return "miss" end
	local dx, dz = o.x - x, o.z - z
	local d = math.max(0.01, math.sqrt(dx * dx + dz * dz))
	dx, dz = dx / d, dz / d
	local power = f.power or 1
	if o.state == "guard" and o.fx * -dx + o.fz * -dz > 0.2 then
		if o.guardT <= K.PERFECT then
			o.stats.perfect += 1
			o.energy, o.ult = math.min(K.ENERGY, o.energy + 20), math.min(K.ULT_MAX, o.ult + 8)
			event(self, { type = "perfect", id = o.id, from = f.id })
			return "perfect"
		end
		o.guard -= m.damage * (if m.breaksGuard then 10 else 1.5)
		o.hp = math.max(1, o.hp - m.damage * power * 0.12)
		if o.guard <= 0 then
			o.guard, o.stunLeft, o.state, o.t = 0, 1.1, "stun", 0
			event(self, { type = "guardbreak", id = o.id, from = f.id })
		else event(self, { type = "blocked", id = o.id, from = f.id }) end
		return "blocked"
	end
	local damage = m.damage * power
	o.comboHits += 1
	o.comboBy, o.comboIdle = f.id, 0
	o.hp -= damage
	f.stats.damage += damage
	o.move, o.buffer = nil, nil
	o.state, o.t, o.stunLeft = if m.knockdown then "knocked" else "stun", 0, if m.knockdown then 0.45 else m.stun
	event(self, { type = "impulse", id = o.id, x = dx * m.push, y = m.lift, z = dz * m.push, set = true })
	event(self, { type = "hit", id = o.id, from = f.id, move = m.id, element = m.element, damage = damage, combo = o.comboHits, heavy = true, stun = o.stunLeft, lift = m.lift, down = o.state == "knocked", launch = false, slam = false, air = o.y > 2 })
	if o.hp <= 0 then
		o.hp, o.state = 0, "dead"
		event(self, { type = "ko", id = o.id, from = f.id, move = m.id })
	end
	return "hit"
end

local function respawn(self: any, id: number, x: number, z: number, hp: number?)
	local f = self.fighters[id]
	f.state, f.t, f.stunLeft, f.move, f.buffer = "idle", 0, 0, nil, nil
	f.comboHits, f.comboTime, f.comboBy, f.comboIdle, f.burnT = 0, 0, 0, 0, 0
	f.x, f.z, f.y, f.hp, f.guard, f.energy, f.invuln = x, z, 0, hp or f.maxHp or K.HP, K.GUARD, K.ENERGY, 2
	event(self, { type = "respawn", id = id, x = x, z = z })
end

local function step(self: any, dt: number, inputs: any): { any }
	local before, moved = {}, {}
	for _, b in self.fighters do
		if b.state == "dead" then continue end
		before[b.id] = b.hp
		if b.solid then
			-- Reach: put its centre where the nearest attacker finds its surface.
			local best, d0 = nil, math.huge
			for _, o in self.fighters do
				if o.team ~= b.team and o.state ~= "dead" then
					local d = (o.x - b.x) ^ 2 + (o.z - b.z) ^ 2
					if d < d0 then best, d0 = o, d end
				end
			end
			moved[b] = { b.x, b.z, b.fx, b.fz }
			local d = math.sqrt(d0)
			if best and d > 0.1 then
				local k = math.min(b.size or 0, d - 0.1) / d
				b.x += (best.x - b.x) * k
				b.z += (best.z - b.z) * k
			end
			b.invuln = 0
		end
	end
	local all = Fight.step(self, dt, inputs)
	for b, at in moved do b.x, b.z, b.fx, b.fz = at[1], at[2], at[3], at[4] end
	local out = {}
	for _, e in all do
		local o = self.fighters[e.id]
		local from = e.from and self.fighters[e.from]
		if (e.type == "hit" or e.type == "beat") and o then
			local k = (if from and not o.solid then from.power or 1 else 1)
			if o.take then k *= o.take(from, { id = e.move }) end
			if k ~= 1 then
				o.hp = if o.state == "dead" then before[o.id] - e.damage * k else o.hp - e.damage * (k - 1)
				if o.solid and o.state == "dead" and o.hp > 0 then o.state = "idle" end
				e.damage *= k
				if k == 0 then e = { type = "blocked", id = e.id, from = e.from } end
			end
		end
		if o and o.solid then
			if e.type == "impulse" or e.type == "down" or e.type == "rise" then continue end
			if e.type == "ko" and o.hp > 0 then continue end
		end
		table.insert(out, e)
	end
	for _, b in self.fighters do
		if b.solid and b.state ~= "dead" then
			b.state, b.stunLeft, b.move, b.comboHits, b.comboTime, b.slamBy, b.flung = "idle", 0, nil, 0, 0, nil, 0
			if b.hp <= 0 then b.hp, b.state = 0, "dead"; table.insert(out, { type = "ko", id = b.id, from = 0, move = "" }) end
		end
	end
	self.events = out
	return out
end

function Compat.on(fight: any)
	if (Fight :: any).hit then return end
	fight.hit, fight.respawn, fight.step = hit, respawn, step
end
return Compat
