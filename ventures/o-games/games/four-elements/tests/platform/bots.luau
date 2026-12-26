--!nocheck
-- Bot fighters for the load and cheat tests: real rules and real bots, on simple physics, with each
-- body moved by its "own device" behind a connection with delay, jitter and stalls.
-- The one place here that knows how fighters are added to the rules.
local Arena = require("../../src/shared/rules/Arena")
local Brain = require("../../src/shared/rules/Brain")
local Fight = require("../../src/shared/rules/Fight")
local Map = require("../../src/shared/rules/Map")
local H = require("../rules/harness")
local Bots = {}
local ELEMENTS = { "Fire", "Water", "Earth", "Air" }
Bots.H = H

-- A fight with `n` fighters; `teams` = 2, or n for everyone against everyone. `grass`: an arena
-- that can burn everywhere, the heaviest case for the ground rules.
function Bots.fight(n, teams, grid, seed, grass)
	local rng = H.rng(seed)
	local arena = Arena.new(grid, grid, if grass then function() return "Grass" end else Map.baseAt)
	local fight = Fight.new(arena, rng)
	local brains = {}
	for i = 1, n do
		local e = { ELEMENTS[(i + seed) % 4 + 1], ELEMENTS[(i + seed + 1) % 4 + 1] }
		local f
		if H.sets then f = fight:add((i - 1) % teams + 1, { sets = H.sets(rng, 2) }) -- the new rules
		else f = fight:add((i - 1) % teams + 1, e, H.loadout(e, 3, rng), H.ults(e, rng)) end
		local a = i / n * 2 * math.pi
		f.x, f.z = math.cos(a) * 14, math.sin(a) * 14
		brains[i] = Brain.new(4, rng)
	end
	return fight, brains, rng
end
function Bots.foe(fight, i)
	local me, best, near = fight.fighters[i], nil, math.huge
	for _, o in fight.fighters do
		if o.team ~= me.team and o.state ~= "dead" then
			local d = (o.x - me.x) ^ 2 + (o.z - me.z) ^ 2
			if d < near then best, near = o, d end
		end
	end
	return best
end
function Bots.think(fight, brains, dt)
	local inputs = {}
	for i, b in brains do
		local foe = Bots.foe(fight, i)
		inputs[i] = if foe then b:input(fight, fight.fighters[i], foe, dt) else { moveX = 0, moveZ = 0, faceX = 0, faceZ = 1 }
	end
	return inputs
end

-- A device and its connection. link = { delay, jitter, stall = seconds, every = seconds }.
-- cheat = nil | "fast" | "faster" | "blink" | "fly".
function Bots.device(fight, i, link, cheat, rng)
	local f = fight.fighters[i]
	local body = { id = i, x = f.x, y = f.y, z = f.z, grounded = true }
	local d = { body = body, vel = {}, toServer = {}, toDevice = {}, stalledUntil = -1, nextStall = rng() * link.every, seen = body, t = 0 }
	local view = { arena = fight.arena, fighters = {}, speedNow = 1 }
	view.fighters[i] = body
	function view.gravity() return if fight.gravity then fight:gravity(f) else 1 end
	function view.speed(_, _) return view.speedNow * (if cheat == "fast" then 1.6 elseif cheat == "faster" then 3 else 1) end
	-- One step: what the server sent `delay` ago arrives, the body moves, and its place is sent back.
	function d:step(dt, input, events, foe)
		self.t += dt
		if self.t >= self.nextStall then
			self.stalledUntil = self.t + link.stall * (0.5 + rng())
			self.nextStall = self.stalledUntil + link.every * (0.5 + rng())
		end
		local pushes = {}
		for _, e in events do if e.type == "impulse" and e.id == i then table.insert(pushes, e) end end
		table.insert(self.toDevice, { at = self.t + link.delay + rng() * link.jitter, speed = fight:speed(f), pushes = pushes })
		local due = {}
		while self.toDevice[1] and self.toDevice[1].at <= self.t and self.t >= self.stalledUntil do
			local m = table.remove(self.toDevice, 1)
			view.speedNow = m.speed
			for _, e in m.pushes do table.insert(due, e) end
		end
		H.physics(view, self.vel, { [i] = input }, due, dt)
		if cheat == "blink" and self.t % 2 < dt and foe then body.x, body.z = foe.x - foe.fx * 4, foe.z - foe.fz * 4 end
		if cheat == "fly" then body.y, body.grounded = 12, false end
		table.insert(self.toServer, { at = self.t + link.delay + rng() * link.jitter, x = body.x, y = body.y, z = body.z, grounded = body.grounded })
		while self.toServer[1] and self.toServer[1].at <= self.t and self.t >= self.stalledUntil do self.seen = table.remove(self.toServer, 1) end
		return self.seen
	end
	return d
end
return Bots
