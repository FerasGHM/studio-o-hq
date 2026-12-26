--!strict
-- A stand-in for a player who learns. It sees what is drawn on the ground, sometimes fails to react, and
-- gets better at each attack it has met. The chances are the ones the simulation used for Guardian Fights
-- (sim/guardian.py): level 3 is a beginner, 4.5 an average player, 6 a good one.
local Brain = require("../../src/shared/rules/Brain")
local Course = require("../../src/shared/story/Course")
local Shapes = require("../../src/shared/story/Shapes")
local Moves = require("../../src/shared/rules/Moves")
local Pupil = {}
Pupil.__index = Pupil
Pupil.LEVELS = { beginner = 3, average = 4.5, good = 6 }

-- memory: shared between attempts, so knowledge of the attacks is kept.
function Pupil.new(level: number, rng: () -> number, memory: any?): any
	return setmetatable({ level = level, rng = rng, met = memory or {}, plans = {}, press = 0, side = if rng() < 0.5 then 1 else -1, brain = Brain.new(math.clamp(math.floor(level + 0.5), 1, 8), rng), react = 0.42 - 0.03 * level, pause = 0 }, Pupil)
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

-- Everything drawn on the ground by enemies, bosses and the room.
function Pupil.marks(self: any): { { any } }
	local out, h = {}, self.host
	for _, b in h.bosses do table.insert(out, b.marks); table.insert(out, b.loose) end
	local s = h.stage
	if s then
		table.insert(out, s.nature.marks); table.insert(out, s.nature.loose)
		for _, b in s.bosses do table.insert(out, b.marks); table.insert(out, b.loose) end
		for _, e in s.foes do if e.pattern then table.insert(out, e.pattern.marks) end end
	end
	return out
end

local function walk(me: any, out: any, x: number, z: number): number
	local dx, dz = x - me.x, z - me.z
	local d = math.sqrt(dx * dx + dz * dz)
	if d > 0.3 then out.moveX, out.moveZ, out.faceX, out.faceZ = dx / d, dz / d, dx / d, dz / d end
	return d
end
-- What the chapter asks for apart from fighting. True when it is busy with that.
function Pupil.duty(self: any, stage: any, me: any, foe: any, gap: number, out: any, dt: number): boolean
	local st = stage.step
	if stage.lesson then
		-- Does what the prompt says, after reading it.
		local step = stage.lesson.steps[stage.lesson.at]
		self.pause -= dt
		if stage.lesson.wait > 0 then self.pause = 3; return true end
		if foe then out.faceX, out.faceZ = (foe.x - me.x) / math.max(0.1, gap), (foe.z - me.z) / math.max(0.1, gap) end
		if self.pause > 0 then return true end
		if step == "move" then out.moveX = self.side
		elseif step == "guard" then out.guard = true
		elseif step == "dash" then out.dash = true
		else
			if gap > 4 then walk(me, out, foe.x, foe.z)
			elseif step == "strike" then self.press -= dt; if self.press <= 0 then self.press = 0.3; out.strike = true end
			elseif step == "skill" or step == "react" then self.press -= dt; if self.press <= 0 then self.press = 1.5; out.skill = if step == "react" and me.sets[1].skills[2] then 2 else 1 end end
		end
		return true
	end
	if st.ride then
		local b = stage.riders[me.id]
		self.press -= dt
		if foe and foe.aboard and gap < 9 and self.press <= 0 then -- throw it off the cart
			self.press = 0.9 - 0.08 * self.level
			out.faceX, out.faceZ, out.strike = (foe.x - me.x) / math.max(0.1, gap), (foe.z - me.z) / math.max(0.1, gap), true
		end
		for _, o in st.ride.obstacles do
			if o.s > b.s and o.s < b.s + st.ride.speed * 1.2 then
				local plan = self.plans[o]
				if plan == nil then plan = self.rng() < self:chance("ride") + 0.1; self.plans[o] = plan; self.met.ride = (self.met.ride or 0) + 1 end
				if not plan then break end
				local left = (o.s - b.s) / st.ride.speed
				if o.kind == "ring" then out.steer, out.climb = math.clamp(((o.from or 0) - b.side) / 2, -1, 1), math.clamp(((o.y or 0) - b.up) / 2, -1, 1)
				elseif o.kind == "beam" then out.guard = left < 0.3
				elseif o.kind == "gap" then out.jump = left < 0.12
				else
					local lo, hi = o.from or -st.ride.half, o.to or st.ride.half
					if b.side > lo - 2 and b.side < hi + 2 then out.steer = if (hi + 2 <= st.ride.half and (hi - b.side < b.side - lo or lo - 2 < -st.ride.half)) then 1 else -1 end
				end
				break
			end
		end
		return true
	end
	if st.solve then
		-- A person looks around before the next move.
		self.pause -= dt
		local want = st.solve(stage, me)
		if want and want.act == "jump" then self:go(stage, me, out, want, math.floor(want.x) .. "," .. math.floor(want.z)); return true end
		if want and want.act ~= "fight" and (want.now or not (foe and gap < 9 and foe.y - me.y < 9)) then
			local d = walk(me, out, want.x, want.z)
			if want.act == "hit" then
				if d < 1.5 then
					out.moveX, out.moveZ, out.faceX, out.faceZ = 0, 0, want.fx, want.fz
					self.press -= dt
					if self.press <= 0 then self.press = 0.4 - 0.02 * self.level; out.strike = true end
				end
				return true
			end
			if want.act == "stand" then if d < 0.8 then out.moveX, out.moveZ = 0, 0 end; return true end
			if d < 5 then
				out.moveX, out.moveZ = 0, 0
				if self.pause <= 0 and me.state == "idle" then out.strike = true; self.pause = 0.9 + self.rng() * (2.2 - 0.25 * self.level) end
			end
			return true
		end
		if want and want.act == "fight" and not foe then return true end
	end
	if st.hold then
		local d = math.sqrt((me.x - st.hold.x) ^ 2 + (me.z - st.hold.z) ^ 2)
		if d > st.hold.r * 0.7 and not (foe and gap < 7 and d < st.hold.r) then walk(me, out, st.hold.x, st.hold.z); return true end
	end
	if st.route then
		if foe and gap < 8 and foe.y < me.y + 6 and foe.y > me.y - 6 then return false end
		self:follow(stage, me, out, dt)
		return true
	end
	if st.reach and not foe then walk(me, out, st.reach.x, st.reach.z); return true end
	return false
end
-- Along the route from point to point, waiting for moving ledges and jumping over gaps.
function Pupil.follow(self: any, stage: any, me: any, out: any, dt: number)
	local route = stage.step.route
	local s = Course.along(route, me.x, me.y, me.z)
	local from = 0
	local goal, nextAt = route[#route], 0
	for i = 2, #route do
		local a, b = route[i - 1], route[i]
		from += math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2 + (b.z - a.z) ^ 2)
		if from > s + 1.2 then goal, nextAt = b, i; break end
	end
	-- Somebody a fight has put before the start of the way goes to its first point.
	if s < 1.2 and math.sqrt((me.x - route[1].x) ^ 2 + (me.z - route[1].z) ^ 2) > 3 then goal, nextAt = route[1], 1 end
	self:go(stage, me, out, goal, nextAt)
	-- Nobody walks into a mark they have already seen.
	if out.moveX ~= 0 or out.moveZ ~= 0 then
		local l = math.max(1, math.sqrt(out.moveX ^ 2 + out.moveZ ^ 2))
		for ahead = 1, 3 do
			if danger(self.seen or {}, me, me.x + out.moveX / l * ahead, me.z + out.moveZ / l * ahead, 0.5) then out.moveX, out.moveZ, out.jump = 0, 0, nil; break end
		end
	end
end
-- Towards one place, jumping where the ground ends. key: what a misjudged jump is remembered by.
function Pupil.go(self: any, stage: any, me: any, out: any, goal: any, nextAt: any)
	local dx, dz = goal.x - me.x, goal.z - me.z
	local d = math.sqrt(dx * dx + dz * dz)
	if d < 0.3 then return end
	dx, dz = dx / d, dz / d
	out.faceX, out.faceZ = dx, dz
	if not me.grounded then out.moveX, out.moveZ = dx * math.min(1, d / 2), dz * math.min(1, d / 2); return end
	-- Is there ground one step ahead?
	local ahead = stage:floor(me.x + dx * 1.6, me.z + dz * 1.6, me.y)
	local higher = stage.course:blocked(me.x + dx * 1.6, me.z + dz * 1.6, stage.t, me.y)
	-- care: jumps that leave this much room and start that much before the edge, for real bodies (film/).
	local care = self.care or 0
	local onward = ahead and ahead > me.y - 6 and not higher
	local far = if onward and care > 0 then stage:floor(me.x + dx * (1.6 + care), me.z + dz * (1.6 + care), me.y) else ahead
	if onward and far and far > me.y - 6 then out.moveX, out.moveZ = dx, dz; return end
	-- A jump: where would it land? 58 up against 196 down carries 0.59 s, 13 studs on the level.
	for try = 4, 13 do
		local x, z = me.x + dx * try, me.z + dz * try
		local t = try / 22
		local y = me.y + 58 * t - 98 * t * t
		local land = nil
		for i, sol in stage.course.solids do
			local at, there = stage.course:at(i, stage.t + t)
			if there and not sol.water and Course.over(sol, at, x, z, -0.6 - care / 2) and at.y <= y + 0.6 - care and at.y > me.y - 7 then land = at end
		end
		if land then
			-- Sometimes a person misjudges it.
			local plan = self.plans[nextAt]
			if plan == nil or plan.at ~= math.floor(stage.t / 1.5) then plan = { at = math.floor(stage.t / 1.5), ok = self.rng() < self:chance("jump") + 0.25 }; self.plans[nextAt] = plan; self.met.jump = (self.met.jump or 0) + 1 end
			if plan.ok or self.rng() < 0.02 then out.jump, out.moveX, out.moveZ = true, dx, dz end
			return
		end
	end
	if onward then out.moveX, out.moveZ = dx, dz; return end
	if higher and care == 0 then out.jump, out.moveX, out.moveZ = true, dx, dz end
end

-- What it does this step, as a brain. Nobody walks off a roof while fighting.
function Pupil.input(self: any, fight: any, me: any, foe: any, dt: number): any
	self.busy = false
	local out = self:decide(fight, me, foe, dt)
	local stage = self.host.stage
	if stage and not self.busy and me.grounded and (out.moveX ~= 0 or out.moveZ ~= 0) then
		local l = math.max(1, math.sqrt(out.moveX ^ 2 + out.moveZ ^ 2))
		local there = stage:floor(me.x + out.moveX / l * 2.5, me.z + out.moveZ / l * 2.5, me.y)
		if (not there or there < me.y - 6) and stage:floor(me.x, me.z, me.y) then out.moveX, out.moveZ, out.dash = 0, 0, nil end
	end
	return out
end
function Pupil.decide(self: any, _fight: any, me: any, _foe: any, dt: number): any
	local host = self.host
	local rng = self.rng
	local out = { moveX = 0, moveZ = 0, faceX = me.fx, faceZ = me.fz } :: any
	-- What it is hunting: the nearest enemy it can reach.
	local foe, d0 = nil, math.huge
	for _, o in host.fight.fighters do
		if o.team ~= me.team and o.state ~= "dead" then
			local d = math.sqrt((o.x - me.x) ^ 2 + (o.z - me.z) ^ 2) - (o.size or 0) + math.abs(o.y - me.y) * 0.5
			if d < d0 then foe, d0 = o, d end
		end
	end
	if me.state == "stun" or me.state == "knocked" then
		if me.comboHits >= 3 and me.escapeCd <= 0 and rng() < 0.03 * self.level * dt * 60 * 0.2 then out.dash = true end
		return out
	end
	-- Look at the ground.
	local seen, soon = {}, math.huge
	for _, list in self:marks() do
		for _, m in list do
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
	self.seen = seen
	if #seen > 0 and danger(seen, me, me.x, me.z, 1) and (me.state == "idle" or me.state == "guard") then
		-- The nearest safe place, looking all round.
		local best, near = nil, math.huge
		for ring = 1, 10 do
			for n = 0, 15 do
				local a = n * math.pi / 8
				local x, z = me.x + math.cos(a) * ring * 3.5, me.z + math.sin(a) * ring * 3.5
				if (not host.half or math.abs(x) < host.half and math.abs(z) < host.half) and (not host.stage or (host.stage:floor(x, z, me.y) or -99) > me.y - 3) and not danger(seen, me, x, z, 1.5) then best, near = { x, z }, ring * 3.5; break end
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
	if host.stage and self:duty(host.stage, me, foe, d0, out, dt) then self.busy = true; return out end
	if not foe then return out end
	-- Against fighters it is the bot the battles were balanced with; a boss needs no duelling.
	if foe.take and not foe.solid and foe.y - me.y < 9 and foe.y - me.y > -4 then -- armoured in front: get behind it
		local dx, dz = (me.x - foe.x) / math.max(0.1, d0), (me.z - foe.z) / math.max(0.1, d0)
		if dx * foe.fx + dz * foe.fz > 0 and d0 < 12 then
			local s = if dx * foe.fz - dz * foe.fx > 0 then 1 else -1
			out.moveX, out.moveZ, out.faceX, out.faceZ = dz * s - dx * (d0 - 6) * 0.2, -dx * s - dz * (d0 - 6) * 0.2, -dx, -dz
			return out
		end
		Pupil.fight(self, me, foe, d0, out, dt)
		return out
	end
	if not foe.solid and foe.y - me.y < 9 and foe.y - me.y > -4 and foe.invuln <= 0.6 then return self.brain:input(host.fight, me, foe, dt) end
	Pupil.fight(self, me, foe, d0, out, dt)
	return out
end

-- Walk up to it and hit it.
function Pupil.fight(self: any, me: any, foe: any, gap: number, out: any, dt: number)
	local dx, dz = foe.x - me.x, foe.z - me.z
	local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
	dx, dz = dx / d, dz / d
	out.faceX, out.faceZ = dx, dz
	if foe.y - me.y > 9 or foe.y - me.y < -4 then -- out of reach: stay ready nearby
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
