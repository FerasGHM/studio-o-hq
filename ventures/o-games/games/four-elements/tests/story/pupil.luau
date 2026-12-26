--!strict
-- A stand-in for a player who learns. It sees what is drawn on the ground, sometimes fails to react, and
-- gets better at each attack it has met. The chances are the ones the simulation used for Guardian Fights
-- (sim/guardian.py): level 3 is a beginner, 4.5 an average player, 6 a good one.
local Shapes = require("../../src/shared/story/Shapes")
local Moves = require("../../src/shared/rules/Moves")
local Pupil = {}
Pupil.__index = Pupil
Pupil.LEVELS = { beginner = 3, average = 4.5, good = 6 }

-- memory: shared between attempts, so knowledge of the attacks is kept.
function Pupil.new(level: number, rng: () -> number, memory: any?): any
	return setmetatable({ level = level, rng = rng, met = memory or {}, plans = {}, press = 0, side = if rng() < 0.5 then 1 else -1, react = 0.42 - 0.03 * level, goal = nil :: any }, Pupil)
end
function Pupil.chance(self: any, id: string): number
	return math.min(0.95, 0.42 + 0.035 * self.level + 0.2 * (1 - 0.8 ^ ((self.met[id] or 0) / 3)))
end

local function danger(marks: { any }, me: any, x: number, z: number, margin: number): boolean
	for _, m in marks do
		if m.attack.jump or m.prey2 and m.prey ~= me.id then continue end
		local steps = if m.shape.kind == "sweep" or m.shape.kind == "ring" then 4 else 0
		for n = 0, steps do if Shapes.inside(m.shape, m.at, if steps > 0 then n / steps else 0, x, z, margin) then return true end end
	end
	return false
end

function Pupil.input(self: any, _fight: any, me: any, _foe: any, dt: number): any
	local host = self.host
	local rng = self.rng
	local out = { moveX = 0, moveZ = 0, faceX = me.fx, faceZ = me.fz } :: any
	-- What it is hunting: the nearest enemy it can reach.
	local foe, d0 = nil, math.huge
	for _, o in host.fight.fighters do
		if o.team ~= me.team and o.state ~= "dead" then
			local d = math.sqrt((o.x - me.x) ^ 2 + (o.z - me.z) ^ 2) - (o.size or 0) + math.abs(o.y) * 0.5
			if d < d0 then foe, d0 = o, d end
		end
	end
	if me.state == "stun" or me.state == "knocked" then
		if me.comboHits >= 3 and me.escapeCd <= 0 and rng() < 0.03 * self.level * dt * 60 * 0.2 then out.dash = true end
		return out
	end
	-- Look at the ground.
	local seen, soon = {}, math.huge
	for _, b in host.bosses do
		for _, m in b.marks do
			local plan = self.plans[m]
			if not plan then
				self.met[m.attack.id] = (self.met[m.attack.id] or 0) + 1
				plan = { ok = rng() < self:chance(m.attack.id), at = m.t + self.react * (0.8 + 0.4 * rng()) }
				self.plans[m] = plan
			end
			if plan.ok and m.t >= plan.at then
				if m.attack.jump then
					-- Leave the ground just before the wave or the arm arrives.
					local d = math.sqrt((me.x - m.at.x) ^ 2 + (me.z - m.at.z) ^ 2)
					local wait = m.show - m.t
					if m.shape.kind == "ring" then wait += m.active * math.clamp((d - (m.shape.width or 3) - (m.shape.inner or 0)) / math.max(1, m.shape.range - (m.shape.inner or 0)), 0, 1)
					elseif m.shape.kind == "sweep" then
						for n = 0, 12 do if Shapes.inside(m.shape, m.at, n / 12, me.x, me.z, 1) then wait += m.active * n / 12; break end end
					end
					if wait > -0.05 and wait < 0.16 and me.grounded then out.jump = true end
				else
					table.insert(seen, m)
					soon = math.min(soon, m.show - m.t)
				end
			end
		end
	end
	if #seen > 0 and danger(seen, me, me.x, me.z, 1) and (me.state == "idle" or me.state == "guard") then
		-- The nearest safe place, looking all round.
		local best, near = nil, math.huge
		for ring = 1, 10 do
			for n = 0, 15 do
				local a = n * math.pi / 8
				local x, z = me.x + math.cos(a) * ring * 3.5, me.z + math.sin(a) * ring * 3.5
				if math.abs(x) < host.half and math.abs(z) < host.half and not danger(seen, me, x, z, 1.5) then best, near = { x, z }, ring * 3.5; break end
			end
			if best then break end
		end
		local guardable = true
		for _, m in seen do if m.attack.guard == "no" then guardable = false end end
		if best and (near <= math.max(0.05, soon) * 22 or not guardable or me.dashCd <= 0) then
			out.moveX, out.moveZ = (best[1] - me.x) / near, (best[2] - me.z) / near
			if near > soon * 22 and me.dashCd <= 0 then out.dash = true end
		elseif guardable and soon < 0.4 then
			local m = seen[1]
			local x, z = m.at.x - me.x, m.at.z - me.z
			local d = math.max(0.1, math.sqrt(x * x + z * z))
			out.faceX, out.faceZ, out.guard = x / d, z / d, soon < 0.15 or m.attack.guard ~= "perfect"
		end
		return out
	end
	if self.goal then -- something other than a fight to do: run, or work a device
		return self.goal(self, host, me, out, foe, d0, dt)
	end
	if foe then Pupil.fight(self, me, foe, d0, out, dt) end
	return out
end

-- Walk up to it and hit it.
function Pupil.fight(self: any, me: any, foe: any, gap: number, out: any, dt: number)
	local dx, dz = foe.x - me.x, foe.z - me.z
	local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
	dx, dz = dx / d, dz / d
	out.faceX, out.faceZ = dx, dz
	if foe.y > 9 or foe.y < -4 then -- out of reach: stay ready nearby
		if d > 14 then out.moveX, out.moveZ = dx, dz else out.moveX, out.moveZ = -dz * self.side * 0.5, dx * self.side * 0.5 end
		return
	end
	if gap > 6 then
		out.moveX, out.moveZ = dx, dz
		if gap > 22 and me.dashCd <= 0 and self.rng() < 0.02 * self.level then out.dash = true end
		if gap > 10 then return end
	end
	self.press -= dt
	if self.press > 0 then return end
	self.press = 0.32 - 0.02 * self.level + self.rng() * 0.15
	if me.ult >= 100 and me.grounded and gap < 8 then out.ult = true; return end
	if self.rng() < 0.35 then
		local list = me.sets[me.set].skills
		local k = math.floor(self.rng() * #list) + 1
		local m = Moves.ById[list[k]]
		if m and not me.cds[list[k]] and me.energy >= m.energy and gap < m.shape.range + (m.shape.radius or 0) then out.skill = k; return end
	end
	if gap < 6.5 then out.strike = true end
end
return Pupil
