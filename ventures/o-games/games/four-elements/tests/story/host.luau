--!strict
-- A small stand-in for the Story server: runs fights with any number of fighters without Roblox, with
-- simple physics close to the real game's. Used by the story and guardians tests.
--   local h = Host.new({ seed = 1, hook = stage })   h:player({ "Fire" })   h:boss(def)   h:step()
local Arena = require("../../src/shared/rules/Arena")
local Fight = require("../../src/shared/rules/Fight")
local Map = require("../../src/shared/rules/Map")
local Skills = require("../../src/shared/content/Skills")
local Pattern = require("../../src/shared/story/Pattern")
local Host = {}
Host.__index = Host
Host.DT, Host.WALK, Host.GRAVITY, Host.JUMP = 1 / 60, 22, 196, 58

function Host.rng(seed: number): () -> number
	local s = (seed * 7919 + 17) % 2147483647
	for _ = 1, 5 do s = (s * 48271) % 2147483647 end
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

-- opts: seed, ground(x, z) of the arena grid, grid, edge, hook = { before?, after?, result?, floor?, drift? }
-- hook.floor(x, z, t, y) -> height of what one can stand on, or nil for a hole; default 0 everywhere.
function Host.new(opts: any): any
	local rng = Host.rng(opts.seed or 1)
	local grid = opts.grid or Map.SIZE
	local fight: any = Fight.new(Arena.new(grid, grid, opts.ground or Map.baseAt), rng)
	if opts.edge then fight.edge = opts.edge end
	return setmetatable({ fight = fight, rng = rng, hook = opts.hook or {}, half = opts.half or grid * 2 - 4, brains = {}, vel = {}, inputs = {}, counts = {}, bosses = {}, t = 0, events = {} }, Host)
end

-- What a player owns early on: the first two or three basic skills of the element and a basic ultimate.
function Host.kit(...: string): any
	local sets = {}
	for _, e in { ... } do
		local skills = Skills.of("skill", e, "basic")
		table.insert(sets, { skills = { skills[1], skills[2] }, ult = Skills.of("ult", e, "basic")[1], lead = e, name = "" })
	end
	return { sets = sets }
end
-- brain: anything with :input(fight, me, foe, dt), as Session wants it; a Pupil also gets the host. nil = a statue.
function Host.add(self: any, team: number, kit: any, brain: any?, at: { number }?): any
	local f = self.fight:add(team, kit)
	f.x, f.z = if at then at[1] else 0, if at then at[2] else 0
	if at and at[3] then f.y = at[3] end
	self.brains[f.id], self.vel[f.id] = brain, { x = 0, y = 0, z = 0, t = 0 }
	if brain then brain.host = self end
	return f
end
-- Adds a boss to the enemy team and runs its pattern after every step.
function Host.boss(self: any, def: any, opts: any?, at: { number }?): any
	local f = self:add(2, Host.kit(def.element), nil, at or { 0, 0 })
	local o = table.clone(opts or {} :: any)
	o.rng = self.rng
	local b = Pattern.new(self.fight, f, def, o)
	table.insert(self.bosses, b)
	return b
end

-- The nearest living opponent, as Session gives it to a brain.
function Host.foe(self: any, f: any): any
	local best, d0 = nil, math.huge
	for _, o in self.fight.fighters do
		if o.team ~= f.team and o.state ~= "dead" then
			local d = (o.x - f.x) ^ 2 + (o.z - f.z) ^ 2
			if d < d0 then best, d0 = o, d end
		end
	end
	return best
end

function Host.physics(self: any, dt: number)
	local fight, hook = self.fight, self.hook
	for _, e in self.events do
		if e.type == "impulse" then
			local v = self.vel[e.id]
			self.vel[e.id] = { x = e.x, y = if e.y ~= 0 then e.y else v.y, z = e.z, t = 0.22 }
		end
	end
	for _, f in fight.fighters do
		if f.solid or f.state == "dead" then continue end
		local v, i = self.vel[f.id], self.inputs[f.id]
		v.t -= dt
		if v.t <= 0 and (f.grounded or v.jumped) then
			local sp = fight:speed(f) * Host.WALK * (if hook.speed then hook:speed(f) else 1)
			local l = if i then math.max(1, math.sqrt(i.moveX ^ 2 + i.moveZ ^ 2)) else 1
			v.x, v.z = if i then i.moveX / l * sp else 0, if i then i.moveZ / l * sp else 0
		end
		if i and i.jump and f.grounded and f.state == "idle" then v.y, v.jumped = Host.JUMP, true end
		for _, b in self.bosses do -- lunges stop at its body
			local gx, gz = b.f.x - f.x, b.f.z - f.z
			if v.t > 0 and math.abs(b.f.y - f.y) < 8 and gx * gx + gz * gz < (b.f.size + 3) ^ 2 and v.x * gx + v.z * gz > 0 then v.x, v.z = 0, 0 end
		end
		v.y -= Host.GRAVITY * fight:gravity(f) * dt
		local dx, dz = 0, 0
		if hook.drift then dx, dz = hook:drift(f) end
		local nx, nz = f.x + (v.x + dx) * dt, f.z + (v.z + dz) * dt
		if not fight.arena:wallBetween(f.x, f.z, nx, nz) then f.x, f.z = nx, nz end
		if self.half then f.x, f.z = math.clamp(f.x, -self.half, self.half), math.clamp(f.z, -self.half, self.half) end
		local y = f.y + v.y * dt
		local floor = 0
		if hook.floor then floor = hook:floor(f.x, f.z, self.t, f.y) or -math.huge end
		if y <= floor and f.y >= floor - 1.2 and v.y <= 0 then y, v.y, v.jumped = floor, 0, false end
		f.y, f.grounded = y, y <= floor + 0.05
	end
end

function Host.step(self: any): { any }
	local dt = Host.DT
	self.t += dt
	table.clear(self.inputs)
	for id, b in self.brains do
		local f = self.fight.fighters[id]
		if f.state ~= "dead" and not f.gone then self.inputs[id] = b:input(self.fight, f, self:foe(f), dt) end
	end
	if self.hook.before then self.hook:before(self.fight, self.inputs, dt) end
	self.events = self.fight:step(dt, self.inputs)
	self.said = {}
	for _, b in self.bosses do for _, m in b:step(dt) do table.insert(self.said, m) end end
	if self.hook.after then self.hook:after(self.fight, self.events, dt) end
	for _, e in self.events do self.counts[e.type] = (self.counts[e.type] or 0) + 1 end
	self:physics(dt)
	return self.events
end
-- Runs until done() is true or `limit` seconds pass. Returns whether it was done, and the time.
function Host.run(self: any, limit: number, done: () -> boolean): (boolean, number)
	while self.t < limit do
		self:step()
		if done() then return true, self.t end
	end
	return false, self.t
end
return Host
