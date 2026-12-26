--!strict
-- A small stand-in for the Story server: runs fights with any number of fighters without Roblox, with
-- simple physics close to the real game's. Used by the story and guardians tests.
--   local h = Host.chapter(chapter, { level = 4.5, seed = 1 })   h:run(900, function() return h.stage.over ~= nil end)
--   local h = Host.new({ seed = 1 })   h:add(1, Host.kit("Fire"), brain)   h:boss(def)   h:step()   for one boss alone
local Arena = require("../../src/shared/rules/Arena")
local Fight = require("../../src/shared/rules/Fight")
local Map = require("../../src/shared/rules/Map")
local Skills = require("../../src/shared/content/Skills")
local Pattern = require("../../src/shared/story/Pattern")
local Ride = require("../../src/shared/story/Ride")
local Stage = require("../../src/shared/story/Stage")
local Walk = require("../../src/shared/story/Walk")
local Pupil = require("./pupil")
local Host = {}
Host.__index = Host
Host.DT = 1 / 60

function Host.rng(seed: number): () -> number
	local s = (seed * 7919 + 17) % 2147483647
	for _ = 1, 5 do s = (s * 48271) % 2147483647 end
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

-- opts: seed, ground(x, z) of the arena grid, grid, edge, half (how far one can walk; false = no limit)
function Host.new(opts: any): any
	local rng = Host.rng(opts.seed or 1)
	local grid = opts.grid or Map.SIZE
	local fight: any = Fight.new(Arena.new(grid, grid, opts.ground or Map.baseAt), rng)
	if opts.edge then fight.edge = opts.edge end
	return setmetatable({ fight = fight, rng = rng, stage = nil :: any, half = if opts.half ~= nil then opts.half else grid * 2 - 4, brains = {}, vel = {}, inputs = {}, counts = {}, bosses = {}, t = 0, events = {} }, Host)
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
	self.brains[f.id], self.vel[f.id] = brain, Walk.new()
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
	local fight, stage = self.fight, self.stage
	for _, e in self.events do if e.type == "impulse" then Walk.push(self.vel[e.id], e.x, e.y, e.z) end end
	for _, f in fight.fighters do
		if f.solid or f.state == "dead" or f.gone then continue end
		local i = self.inputs[f.id]
		local rider = stage and stage.step.ride and stage.riders[f.id]
		if rider then
			local r = stage.step.ride
			rider.now = nil
			local b = table.clone(rider)
			Ride.move(r, b, if i then i.steer or 0 else 0, if i then i.climb or 0 else 0, i ~= nil and i.jump == true, dt)
			rider.now, rider.side, rider.up, rider.hop, rider.vy = b.s, b.side, b.up, b.hop, b.vy
			local p = Ride.place(stage.step.route, b)
			f.x, f.y, f.z, f.grounded = p.x, p.y, p.z, b.hop == 0
		else Walk.step(self, f, self.vel[f.id], i, dt, getmetatable(self.brains[f.id]) ~= Pupil) end
	end
end

-- Runs a chapter. opts: level of the player (default 4.5), kit, seed, rank, players, from, memory.
function Host.chapter(chapter: any, opts: any): any
	local h = Host.new({ seed = opts.seed, ground = Stage.ground(chapter), half = if chapter.ground then (chapter.reach or 52) + 4 else false, edge = if chapter.ground then nil else math.huge })
	h.said, h.log = {}, {}
	local world = {
		fight = h.fight, rng = h.rng,
		spawn = function(s: any): any
			local f = h:add(s.team, s.kit, s.brain, { s.at.x, s.at.z })
			f.y = h.stage and h.stage:floor(s.at.x, s.at.z, 1e3) or 0
			if s.what == "foe" then f.brainOf = function(b) h.brains[f.id] = b end end
			return f
		end,
		remove = function(id: number) h.fight.fighters[id].state, h.fight.fighters[id].gone = "dead", true end,
		place = function(id: number, x: number, y: number, z: number)
			local f = h.fight.fighters[id]
			f.x, f.y, f.z, h.vel[id] = x, y, z, Walk.new()
		end,
		say = function(kind: string, info: any)
			h.log[kind] = (h.log[kind] or 0) + 1
			if opts.watch then opts.watch(kind, info, h) end
		end,
	}
	local team = {}
	for i = 1, opts.players or 1 do
		local kit = opts.kit or Host.kit("Water")
		table.insert(team, h:add(1, kit, Pupil.new(opts.level or 4.5, h.rng, opts.memory)))
	end
	h.stage = Stage.new(chapter, world, team, { rank = opts.rank, from = opts.from, phase = opts.phase, mine = opts.kit or Host.kit("Water") })
	h.players = team
	-- As on the server: sticky ground slows through the rules' own speed.
	h.fight.speed = function(fight, f) return Fight.speed(fight, f) * h.stage:speed(f) end
	return h
end

function Host.step(self: any): { any }
	local dt = Host.DT
	self.t += dt
	table.clear(self.inputs)
	for id, b in self.brains do
		local f = self.fight.fighters[id]
		if f.state ~= "dead" and not f.gone then self.inputs[id] = b:input(self.fight, f, self:foe(f), dt) end
	end
	if self.stage then self.stage:before(self.fight, self.inputs, dt) end
	self.events = self.fight:step(dt, self.inputs)
	for _, b in self.bosses do for _, m in b:step(dt) do if self.said then table.insert(self.said, m) end end end
	if self.stage then self.stage:after(self.fight, self.events, dt) end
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
