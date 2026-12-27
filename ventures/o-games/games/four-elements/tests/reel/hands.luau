--!nocheck
-- Turns a plan (takes.luau) into the inputs of a fighter, one step after the other. No Roblox in here.
local Hands = {}
Hands.__index = Hands
function Hands.new(plan, brain) return setmetatable({ plan = plan, brain = brain, n = 1, t = 0, hits = 0, last = -9, clock = 0, armed = false }, Hands) end
local BUSY = { stun = true, knocked = true, down = true, held = true, dead = true }
function Hands.next(self) self.n += 1; self.t, self.hits, self.armed = 0, 0, false end
-- Called once per rules step, with what the last step reported.
function Hands.input(self, fight, me, foe, dt)
	local x, z = foe.x - me.x, foe.z - me.z
	local d = math.max(0.1, math.sqrt(x * x + z * z))
	x, z = x / d, z / d
	local q = { moveX = 0, moveZ = 0, faceX = x, faceZ = z }
	self.clock += dt
	local s = self.plan[self.n]
	if not s then return q end
	-- Being hit stops the clock of a step, not the plan.
	if BUSY[me.state] or me.state == "held" then return q end
	self.t += dt
	local what, v = s[1], s[2]
	local function press(k, value) if self.clock - self.last > 0.05 then self.last = self.clock; q[k] = value end end
	local function near(to) if d > to then q.moveX, q.moveZ = x, z end end
	local down = foe.state == "down" or foe.state == "knocked" or foe.invuln > 0
	if what == "wait" then if self.t >= v then self:next() end
	elseif what == "go" then
		near(v)
		if d <= v and not down then self:next() elseif self.t > 4 then self:next() end
	elseif what == "circle" then
		q.moveX, q.moveZ = -z, x
		if self.t >= v then self:next() end
	elseif what == "guard" then
		q.guard = true
		if self.t >= v then self:next() end
	elseif what == "strikes" then
		if me.state ~= "startup" then near(4) end
		local now = me.move and string.find(me.move.id, "Strike") and me.move
		if now and now ~= self.seen then self.seen = now; self.hits += 1 end
		if self.hits < v then press("strike", true)
		elseif me.state == "recovery" or me.state == "idle" then self.seen = nil; self:next() end
		if self.t > 3 then self:next() end
	elseif what == "skill" then
		if me.cds[v] and self.armed then
			if me.state == "idle" or me.state == "recovery" then self:next() end
			return q
		end
		self.armed = true
		local set, slot = nil, nil
		for i, list in me.sets do local k = table.find(list.skills, v); if k then set, slot = i, k end end
		if set ~= me.set then press("swap", set) else press("skill", slot) end
		if self.t > 1.5 then self:next() end
	elseif what == "chase" then
		if foe.launchT > 0 then press("dash", true) end
		if me.state == "dash" then self.armed = true elseif self.armed or self.t > 0.6 then self:next() end
	elseif what == "ult" then
		near(5)
		if me.ult < 50 then self:next(); return q end
		if d < 9 and not down then press("ult", true) end
		if self.t > 5 then self:next() end
	elseif what == "brain" then return self.brain:input(fight, me, nil, dt) end
	return q
end
return Hands
