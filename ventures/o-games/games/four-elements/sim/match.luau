--!strict
-- Runs whole matches without Roblox: Duel, Teams and Brawl.
local Moves = require("./moves")
local Arena = require("../src/shared/Arena")
local Map = require("../src/shared/Map")
local Fight = require("./fight")
local Brain = require("./brain")
local C = require("./config")
local M = {}
local G, WALK, DT = 196, 22, 1 / 60

function M.rng(seed: number): () -> number
	local s = (seed * 7919 + 13) % 2147483647
	if s <= 0 then s += 2147483646 end
	for _ = 1, 5 do s = (s * 48271) % 2147483647 end
	return function() s = (s * 48271) % 2147483647; return s / 2147483647 end
end
local function any(rng, t) return t[math.floor(rng() * #t) + 1] end
M.any = any

-- What the player owns decides which sets can be built. nil = everything on sale at launch.
function M.set(rng: () -> number, own: { skills: { string }, ults: { string } }?, avoid: { [string]: boolean }?): any
	local pool = {}
	for _, id in (if own then own.skills else Moves.Launch) do if not (avoid and avoid[id]) then table.insert(pool, id) end end
	local out = {}
	for _ = 1, math.min(3, #pool) do table.insert(out, table.remove(pool, math.floor(rng() * #pool) + 1)) end
	local ult: string
	if own then ult = any(rng, own.ults) else
		local e = any(rng, Moves.ELEMENTS)
		ult = Moves.Ultimates[e][math.floor(rng() * 3) + 1].id
	end
	return { skills = out, ult = ult, lead = Moves.ById[any(rng, out)].element }
end
function M.sets(rng: () -> number, n: number, own: any?): { any }
	local a = M.set(rng, own)
	if n == 1 then return { a } end
	local avoid = {}
	for _, id in a.skills do avoid[id] = true end
	return { a, M.set(rng, own, avoid) }
end

function M.physics(fight: any, vel: any, inputs: any, half: number)
	for _, e in fight.events do
		if e.type == "impulse" then vel[e.id] = { x = e.x, y = if e.y ~= 0 or not vel[e.id] then e.y else vel[e.id].y, z = e.z, t = 0.22 } end
	end
	for _, f in fight.fighters do
		if f.state == "dead" then continue end
		local v = vel[f.id]
		if not v then v = { x = 0, y = 0, z = 0, t = 0 }; vel[f.id] = v end
		v.t -= DT
		if v.t <= 0 and f.grounded then
			local i, sp = inputs[f.id], fight:speed(f) * WALK
			local l = if i then math.max(1, math.sqrt(i.moveX ^ 2 + i.moveZ ^ 2)) else 1
			v.x = if i then i.moveX / l * sp else 0
			v.z = if i then i.moveZ / l * sp else 0
		end
		if v.t > 0 then
			for _, o in fight.fighters do
				if o ~= f and o.team ~= f.team and o.state ~= "dead" then
					local gx, gz = o.x - f.x, o.z - f.z
					if gx * gx + gz * gz < 16 and v.x * gx + v.z * gz > 0 then v.x, v.z = 0, 0 end
				end
			end
		end
		v.y -= G * (1 + C.fight.FALL_FASTER * f.air) * DT
		local nx, nz = f.x + v.x * DT, f.z + v.z * DT
		if not fight.arena:wallBetween(f.x, f.z, nx, nz) then f.x, f.z = nx, nz end
		f.x = math.clamp(f.x, -half + 2, half - 2)
		f.z = math.clamp(f.z, -half + 2, half - 2)
		f.y += v.y * DT
		if f.y <= 0 then f.y = 0; v.y = 0 end
		f.grounded = f.y <= 0.05
	end
end

export type Seat = { team: number, level: number, style: string?, sets: { any }, brain: any? }
-- One round. Returns the winning team (0 = draw), the length and the fighters.
function M.round(seats: { Seat }, rng: () -> number, limit: number, watch: any?): (number, number, any)
	local fight: any = Fight.new(Arena.new(Map.SIZE, Map.SIZE, Map.baseAt), rng)
	local brains, count = {}, {}
	for i, s in seats do
		local f = fight:add(s.team, s.sets)
		count[s.team] = (count[s.team] or 0) + 1
		f.x, f.z = (if s.team == 1 then -14 else 14), (count[s.team] - 1) * 8 - 4 * (if #seats > 2 then 1 else 0)
		brains[i] = s.brain or Brain.new(s.level, s.style, rng)
	end
	local vel, hist, t = {}, {}, 0
	while t < limit do
		t += DT
		Brain.record(hist, fight)
		local inputs = {}
		for i, b in brains do inputs[i] = if fight.fighters[i].state == "dead" then nil else b:input(fight, fight.fighters[i], hist, DT) end
		fight:step(DT, inputs)
		M.physics(fight, vel, inputs, 60)
		if watch then watch(fight, t) end
		local w = fight:result()
		if w then return w, t, fight end
	end
	local hp = { 0, 0 }
	for _, f in fight.fighters do hp[f.team] += math.max(0, f.hp) end
	return if hp[1] == hp[2] then 0 elseif hp[1] > hp[2] then 1 else 2, t, fight
end

-- Best of three. Totals per seat are summed over the rounds.
function M.best(seats: { Seat }, seed: number, limit: number, each: any?): any
	local rng = M.rng(seed)
	local won, time, rounds, timeouts = { 0, 0 }, 0, 0, 0
	local tot = {}
	for i in seats do tot[i] = {} end
	while won[1] < C.match.WINS and won[2] < C.match.WINS and rounds < 5 do
		local w, t, fight = M.round(seats, rng, limit)
		rounds += 1
		time += t
		if t >= limit - 0.1 then timeouts += 1 end
		if w > 0 then won[w] += 1 end
		for i, f in fight.fighters do
			for k, v in f.stats do
				tot[i][k] = if string.sub(k, 1, 3) == "max" then math.max(tot[i][k] or 0, v) else (tot[i][k] or 0) + v
			end
			tot[i].by = tot[i].by or {}
			for id, b in f.by do
				local x = tot[i].by[id] or { casts = 0, hits = 0, dmg = 0 }
				x.casts += b.casts; x.hits += b.hits; x.dmg += b.dmg
				tot[i].by[id] = x
			end
		end
		if each then each(fight, t, w) end
	end
	return { winner = if won[1] == won[2] then 0 elseif won[1] > won[2] then 1 else 2, time = time, rounds = rounds, timeouts = timeouts, seats = tot }
end

-- Free for all on a 60 by 60 grid with respawns. Stops after `len` seconds.
function M.brawl(seats: { Seat }, seed: number, len: number): any
	local rng = M.rng(seed)
	local fight: any = Fight.new(Arena.new(60, 60, function(x, z) return Map.baseAt((x - 1) % 30 + 1, (z - 1) % 30 + 1) end), rng)
	fight.edge = 115.5
	local brains, info = {}, {}
	local function place(f) f.x, f.z, f.y = (rng() - 0.5) * 180, (rng() - 0.5) * 180, 0 end
	for i, s in seats do
		local f = fight:add(i, s.sets)
		f.brawl = true
		place(f)
		brains[i] = Brain.new(s.level, s.style, rng)
		info[i] = { kos = 0, deaths = 0, points = 0, streak = 0, minutes = {}, back = 0, ganged = 0, life = 0, dmg = 0 }
	end
	local vel, hist, t = {}, {}, 0
	while t < len do
		t += DT
		Brain.record(hist, fight)
		local inputs = {}
		for i, b in brains do if fight.fighters[i].state ~= "dead" then inputs[i] = b:input(fight, fight.fighters[i], hist, DT) end end
		fight:step(DT, inputs)
		for _, e in fight.events do
			if e.type == "ko" then
				local a, v = info[e.from], info[e.id]
				a.kos += 1; a.points += 2 + (if v.streak >= 3 then 2 else 0); a.streak += 1
				v.deaths += 1; v.streak = 0; v.back = t + 3
				local gang = 0
				for id, left in fight.fighters[e.id].hurtBy do
					if left > 0 then gang += 1; if id ~= e.from then info[id].points += 1 end end
				end
				if gang >= 2 then v.ganged += 1 end
			elseif e.type == "hit" then
				info[e.from].minutes[math.floor(t / 60)] = true
			end
		end
		M.physics(fight, vel, inputs, 120)
		for i, f in fight.fighters do
			if f.state == "dead" and t >= info[i].back then
				f.hp, f.energy, f.guard, f.state, f.t, f.invuln, f.stunLeft = 120, 100, 60, "idle", 0, 2, 0
				f.move, f.cine, f.buffer, f.slamBy, f.flung, f.hurtBy = nil, nil, nil, nil, 0, {}
				f.comboHits, f.comboTime, f.comboBy, f.comboDmg, f.comboSkills = 0, 0, 0, 0, {}
				place(f)
				vel[i] = nil
			end
		end
	end
	return { info = info, fight = fight }
end
return M
