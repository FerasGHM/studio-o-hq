--!strict
-- Runs whole matches without Roblox: Duel, Teams and Brawl, with bots and physics close to the
-- real game's. The method, the seeds and the pairings are those of the simulation in sim/, but
-- the fights are played by the game's own rules and bots.
local Moves = require("../../src/shared/rules/Moves")
local Arena = require("../../src/shared/rules/Arena")
local Fight = require("../../src/shared/rules/Fight")
local Map = require("../../src/shared/rules/Map")
local Brain = require("../../src/shared/rules/Brain")
local Skills = require("../../src/shared/content/Skills")
local H = {}
H.GRAVITY, H.WALK, H.DT = 196, 22, 1 / 60

function H.rng(seed: number): () -> number
	local s = (seed * 7919 + 13) % 2147483647
	if s <= 0 then s += 2147483646 end
	for _ = 1, 5 do s = (s * 48271) % 2147483647 end
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end
function H.any(rng: () -> number, t: { any }): any return t[math.floor(rng() * #t) + 1] end

H.All = {} :: { string } -- all 20 skills, basic before advanced in each element
for _, s in Skills.List do table.insert(H.All, s.id) end

export type Own = { skills: { string }, ults: { string } }
-- A random set out of what a player owns, or out of everything in the game.
function H.set(rng: () -> number, own: Own?, avoid: { [string]: boolean }?): Fight.Set
	local pool = {}
	for _, id in (if own then own.skills else H.All) do if not (avoid and avoid[id]) then table.insert(pool, id) end end
	local ids = {}
	for _ = 1, math.min(3, #pool) do table.insert(ids, table.remove(pool, math.floor(rng() * #pool) + 1) :: string) end
	local ult: string
	if own then ult = H.any(rng, own.ults) else
		local e = H.any(rng, Moves.ELEMENTS)
		ult = Moves.Ultimates[e][math.floor(rng() * 3) + 1].id
	end
	return { skills = ids, ult = ult, lead = Moves.ById[H.any(rng, ids)].element }
end
function H.sets(rng: () -> number, n: number, own: Own?): { Fight.Set }
	local a = H.set(rng, own)
	if n == 1 then return { a } end
	local avoid = {}
	for _, id in a.skills do avoid[id] = true end
	return { a, H.set(rng, own, avoid) }
end
-- One element's three basic skills and its first ultimate: what a new player can own.
function H.basics(e: string): { Fight.Set }
	return { { skills = Skills.of("skill", e, "basic"), ult = Skills.of("ult", e, "basic")[1], lead = e } }
end
function H.one(skills: { string }, ult: string?, lead: string?): { Fight.Set }
	return { { skills = skills, ult = ult or "", lead = lead or Moves.ById[skills[1]].element } }
end

-- place: one of content/Arenas, for its real size and floor.
function H.world(rng: () -> number, cells: number?, place: any?): any
	if place then return Fight.new(Arena.new(place.grid, place.grid, place.ground), rng) end
	local n = cells or Map.SIZE
	return Fight.new(Arena.new(n, n, function(x, z) return Map.baseAt((x - 1) % Map.SIZE + 1, (z - 1) % Map.SIZE + 1) end), rng)
end

function H.physics(fight: any, vel: { [number]: any }, inputs: any, events: { any })
	local half, dt = fight.arena.w * 2, H.DT
	for _, e in events do
		if e.type == "impulse" then vel[e.id] = { x = e.x, y = if e.y ~= 0 or not vel[e.id] then e.y else vel[e.id].y, z = e.z, t = 0.22, blow = e.from ~= nil and not e.pull } end
	end
	for _, f in fight.fighters do
		if f.state == "dead" then continue end
		local v = vel[f.id] or { x = 0, y = 0, z = 0, t = 0 }
		vel[f.id] = v
		v.t -= dt
		if v.t <= 0 and f.grounded then
			local i, sp = inputs[f.id], fight:speed(f) * H.WALK
			local l = if i then math.max(1, math.sqrt(i.moveX ^ 2 + i.moveZ ^ 2)) else 1
			v.x = if i then i.moveX / l * sp else 0
			v.z = if i then i.moveZ / l * sp else 0
		end
		-- Lunges and pulls stop in front of the other fighter, blows do not, as in Push.luau.
		if v.t > 0 and not v.blow then
			for _, o in fight.fighters do
				if o ~= f and o.team ~= f.team and o.state ~= "dead" then
					local gx, gz = o.x - f.x, o.z - f.z
					if gx * gx + gz * gz < 16 and v.x * gx + v.z * gz > 0 then v.x, v.z = 0, 0 end
				end
			end
		end
		v.y -= H.GRAVITY * fight:gravity(f) * dt
		local nx, nz = f.x + v.x * dt, f.z + v.z * dt
		if not fight.arena:wallBetween(f.x, f.z, nx, nz) then f.x, f.z = nx, nz end
		f.x = math.clamp(f.x, -half + 2, half - 2)
		f.z = math.clamp(f.z, -half + 2, half - 2)
		f.y += v.y * dt
		if f.y <= 0 then f.y = 0; v.y = 0 end
		f.grounded = f.y <= 0.05
	end
end

export type Seat = { team: number?, level: number, style: string?, sets: { Fight.Set }, brain: any? }
export type Watch = (fight: any, events: { any }, t: number) -> ()
-- One round. Returns the winning team (0 = draw), its length and the fight.
function H.round(seats: { Seat }, rng: () -> number, limit: number, watch: Watch?, place: any?): (number, number, any)
	local fight = H.world(rng, nil, place)
	local brains, count = {}, {}
	for i, s in seats do
		local team = s.team or i
		local f = fight:add(team, { sets = s.sets })
		count[team] = (count[team] or 0) + 1
		f.x, f.z = (if team == 1 then -14 else 14), (count[team] - 1) * 8 - 4 * (if #seats > 2 then 1 else 0)
		brains[i] = s.brain or Brain.new(s.level, rng, s.style)
	end
	local vel, t = {}, 0
	while t < limit do
		t += H.DT
		local inputs = {}
		for i, b in brains do inputs[i] = if fight.fighters[i].state == "dead" then nil else b:input(fight, fight.fighters[i], nil, H.DT) end
		local events = fight:step(H.DT, inputs)
		H.physics(fight, vel, inputs, events)
		if watch then watch(fight, events, t) end
		local w = fight:result()
		if w then return w, t, fight end
	end
	local hp = { 0, 0 }
	for _, f in fight.fighters do hp[f.team] += math.max(0, f.hp) end
	return if hp[1] == hp[2] then 0 elseif hp[1] > hp[2] then 1 else 2, t, fight
end

-- Best of three. `each` runs after every round.
function H.best(seats: { Seat }, seed: number, limit: number, watch: Watch?, each: ((any, number, number) -> ())?): { winner: number, time: number, rounds: number, timeouts: number }
	local rng = H.rng(seed)
	local won, time, rounds, timeouts = { 0, 0 }, 0, 0, 0
	while won[1] < 2 and won[2] < 2 and rounds < 5 do
		local w, t, fight = H.round(seats, rng, limit, watch)
		rounds += 1
		time += t
		if t >= limit - 0.1 then timeouts += 1 end
		if w > 0 then won[w] += 1 end
		if each then each(fight, t, w) end
	end
	return { winner = if won[1] == won[2] then 0 elseif won[1] > won[2] then 1 else 2, time = time, rounds = rounds, timeouts = timeouts }
end

-- Free for all on the large grid with respawns, for `len` seconds.
function H.brawl(seats: { Seat }, seed: number, len: number, watch: Watch?): any
	local rng = H.rng(seed)
	local fight = H.world(rng, 60)
	fight.brawl = true
	local brains, back = {}, {}
	local function spot(): number return (rng() - 0.5) * 180 end
	for i, s in seats do
		local f = fight:add(i, { sets = s.sets })
		f.x, f.z = spot(), spot()
		brains[i] = Brain.new(s.level, rng, s.style)
	end
	local vel, t = {}, 0
	while t < len do
		t += H.DT
		local inputs = {}
		for i, b in brains do if fight.fighters[i].state ~= "dead" then inputs[i] = b:input(fight, fight.fighters[i], nil, H.DT) end end
		local events = fight:step(H.DT, inputs)
		H.physics(fight, vel, inputs, events)
		for _, e in events do if e.type == "ko" then back[e.id] = t + 3 end end
		if watch then watch(fight, events, t) end
		for i, f in fight.fighters do
			if f.state == "dead" and t >= back[i] then fight:respawn(i, spot(), spot()); vel[i] = nil end
		end
	end
	return fight
end
return H
