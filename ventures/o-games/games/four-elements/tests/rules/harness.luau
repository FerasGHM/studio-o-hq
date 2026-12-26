--!strict
-- Runs full bot fights without Roblox, using simple physics close to the real game's.
local Moves = require("../../src/shared/rules/Moves")
local Arena = require("../../src/shared/rules/Arena")
local Fight = require("../../src/shared/rules/Fight")
local Map = require("../../src/shared/rules/Map")
local Brain = require("../../src/shared/rules/Brain")
local H = {}
H.GRAVITY, H.WALK, H.HALF = 196, 22, 60

function H.rng(seed: number): () -> number
	local s = seed % 2147483647
	if s <= 0 then s += 2147483646 end
	for _ = 1, 5 do s = (s * 48271) % 2147483647 end
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

function H.loadout(elements: { string }, n: number, rng: (() -> number)?): { [string]: { string } }
	local out = {}
	for _, e in elements do
		local ids = {}
		for _, m in Moves.Skills[e] do table.insert(ids, m.id) end
		if rng then
			for i = #ids, 2, -1 do
				local j = math.floor(rng() * i) + 1
				ids[i], ids[j] = ids[j], ids[i]
			end
		end
		while #ids > n do table.remove(ids) end
		out[e] = ids
	end
	return out
end

function H.ults(elements: { string }, rng: () -> number): { [string]: string }
	local out = {}
	for _, e in elements do out[e] = Moves.Ultimates[e][math.floor(rng() * 3) + 1].id end
	return out
end

function H.world(rng: () -> number)
	local arena = Arena.new(Map.SIZE, Map.SIZE, Map.baseAt)
	return Fight.new(arena, rng)
end

function H.physics(fight: any, vel: { any }, inputs: any, events: any, dt: number)
	for _, e in events do
		if e.type == "impulse" then vel[e.id] = { x = e.x, y = if e.y ~= 0 or not vel[e.id] then e.y else vel[e.id].y, z = e.z, t = 0.22 } end
	end
	for _, f in fight.fighters do
		local v = vel[f.id] or { x = 0, y = 0, z = 0, t = 0 }
		vel[f.id] = v
		v.t -= dt
		if v.t <= 0 and f.grounded then
			local i, sp = inputs[f.id], fight:speed(f) * H.WALK
			local l = if i then math.max(1, math.sqrt(i.moveX ^ 2 + i.moveZ ^ 2)) else 1
			v.x = if i then i.moveX / l * sp else 0
			v.z = if i then i.moveZ / l * sp else 0
		end
		-- Lunges and pulls stop in front of the other fighter, as in Push.luau.
		local o = fight.fighters[3 - f.id]
		if o and v.t > 0 then
			local gx, gz = o.x - f.x, o.z - f.z
			if gx * gx + gz * gz < 4 ^ 2 and v.x * gx + v.z * gz > 0 then v.x, v.z = 0, 0 end
		end
		v.y -= H.GRAVITY * dt
		local nx, nz = f.x + v.x * dt, f.z + v.z * dt
		if not fight.arena:wallBetween(f.x, f.z, nx, nz) then f.x, f.z = nx, nz end
		f.x = math.clamp(f.x, -H.HALF + 2, H.HALF - 2)
		f.z = math.clamp(f.z, -H.HALF + 2, H.HALF - 2)
		f.y += v.y * dt
		if f.y <= 0 then f.y = 0; v.y = 0 end
		f.grounded = f.y <= 0.05
	end
end

export type Side = { level: number, elements: { string }, slots: number, brain: any? }
function H.duel(a: Side, b: Side, seed: number, watch: ((any, any, number) -> ())?): { winner: number, time: number, a: any, b: any, fight: any, events: { [string]: number } }
	local rng = H.rng(seed)
	local fight = H.world(rng)
	local sides = { a, b }
	local brains = {}
	for i, s in sides do
		local f = fight:add(i, s.elements, H.loadout(s.elements, s.slots, rng), H.ults(s.elements, rng))
		f.x, f.z = (if i == 1 then -14 else 14), 0
		brains[i] = s.brain or Brain.new(s.level, rng)
	end
	local vel, counts, dt, t = {}, {}, 1 / 60, 0
	while t < 180 do
		t += dt
		local inputs = {}
		for i = 1, 2 do inputs[i] = brains[i]:input(fight, fight.fighters[i], fight.fighters[3 - i], dt) end
		local ev = fight:step(dt, inputs)
		H.physics(fight, vel, inputs, ev, dt)
		for _, e in ev do counts[e.type] = (counts[e.type] or 0) + 1 end
		if watch then watch(fight, ev, t) end
		if fight:result() then break end
	end
	local x, y = fight.fighters[1], fight.fighters[2]
	local w = if x.hp == y.hp then 0 elseif x.hp > y.hp then 1 else 2
	return { winner = w, time = t, a = x, b = y, fight = fight, events = counts }
end
return H
