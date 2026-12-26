--!strict
-- The Ember Fox: fast, small for a Guardian. It sets the meadow on fire and runs through the fires to heal,
-- and it splits into three foxes; the real one leaves burning footprints. Source: plan/modes.md.
-- Owner: Guardian Fights (stream 10).
local HEAL = 0.012 -- share of its health for each fire it runs through
local FIRE = { time = 9, dps = 5 }
local TURN = math.pi * 2 / 3

local function fires(b: any): { any }
	local out = {}
	for _, z in b.zones do if z.radius >= 5 then table.insert(out, z) end end
	return out
end
-- From the fox through the fire farthest from it, so the run is as long as it can be.
local function throughFire(b: any): { any }
	local best, d0 = nil, 0
	for _, z in fires(b) do
		local d = math.sqrt((z.x - b.f.x) ^ 2 + (z.z - b.f.z) ^ 2)
		if d > d0 then best, d0 = z, d end
	end
	if not best then return {} end
	return { { x = b.f.x, z = b.f.z, fx = (best.x - b.f.x) / d0, fz = (best.z - b.f.z) / d0 } }
end
-- Fires under the run go out and heal it, never above where the phase began.
local function feed(b: any, m: any)
	local eaten = 0
	for n = #b.zones, 1, -1 do
		local z = b.zones[n]
		local along = (z.x - m.at.x) * m.at.fx + (z.z - m.at.z) * m.at.fz
		local side = math.abs((z.x - m.at.x) * m.at.fz - (z.z - m.at.z) * m.at.fx)
		if z.radius >= 5 and along >= 0 and along <= m.shape.range and side <= m.shape.width + z.radius then
			table.remove(b.zones, n)
			b:say("zoneend", { id = z.id })
			eaten += 1
		end
	end
	local top = if b.phase > 1 then b.def.phases[b.phase - 1].untilHealth else 1
	b.f.hp = math.min(top * b.f.maxHp, b.f.hp + eaten * HEAL * b.f.maxHp)
	if eaten > 0 then b:say("heal", { id = b.f.id, fires = eaten }) end
end

-- Three foxes circle the meadow, then all run across it. Only the real one leaves footprints.
local RING = 34
local function foxes(b: any): { any }
	local d = b.data
	d.angle, d.way = b.rng() * math.pi * 2, if b.rng() < 0.5 then 1 else -1
	d.me = math.floor(b.rng() * 3)
	local ends = d.angle + d.way * 2.6
	local out = {}
	for n = 0, 2 do
		local a = ends + n * TURN
		table.insert(out, { x = math.cos(a) * RING, z = math.sin(a) * RING, fx = -math.cos(a), fz = -math.sin(a) })
	end
	return out
end
local function split(b: any, dt: number)
	local d, m = b.data, b.marks[1]
	if not (b.attack and b.attack.id == "Split") or b.mode ~= "show" or not m then return end
	local k = math.clamp(m.t / m.show, 0, 1)
	if k < 1 then
		local a = d.angle + d.way * 2.6 * k + d.me * TURN
		b.f.x, b.f.z = math.cos(a) * RING, math.sin(a) * RING
		d.step = (d.step or 0) - dt
		if d.step <= 0 then
			d.step = 0.22
			b:zone(b.f.x, b.f.z, 2, { time = 3, dps = 3 })
		end
	else
		local mine = b.marks[d.me + 1]
		if mine then
			local run = math.clamp((mine.t - mine.show) / mine.active, 0, 1) * RING * 1.7
			b.f.x, b.f.z = mine.at.x + mine.at.fx * run, mine.at.z + mine.at.fz * run
		end
	end
	d.tell = (d.tell or 0) - dt
	if d.tell <= 0 then -- the screens move three foxes; which one is real shows only in the footprints
		d.tell = 0.5
		b:say("foxes", { angle = d.angle, way = d.way, ring = RING, k = k, show = m.show, me = d.me })
	end
end

local pounce = { id = "Pounce", hit = { kind = "circle", range = 0, radius = 7 }, aim = "target", follow = 0.45, travel = "mark", y = 14, delay = 0.95, count = 2, opening = 2.2, damage = 18 }
local dash = { id = "Dash", hit = { kind = "lane", range = 46, width = 4 }, travel = "lane", delay = 0.8, active = 0.35, opening = 2.4, damage = 18, leave = FIRE }
local spin = { id = "TailSpin", hit = { kind = "circle", range = 0, radius = 12 }, delay = 0.75, opening = 2, damage = 16 }
local kindle = { id = "Kindle", hit = { kind = "circle", range = 0, radius = 6 }, aim = "random", marks = 4, delay = 1, opening = 0, damage = 14, leave = { time = 14, dps = 5 } }
local feast = { id = "Feast", hit = { kind = "lane", range = 60, width = 4 }, aim = throughFire, travel = "lane", delay = 1.3, active = 0.5, opening = 3.2, damage = 18, when = function(b: any) return #fires(b) > 0 end, on = { land = feed } }
local splitUp = { id = "Split", hit = { kind = "lane", range = RING * 1.7, width = 4 }, aim = foxes, delay = 3.2, active = 0.5, opening = 4, damage = 20 }
local wildfire = { id = "Wildfire", hit = { kind = "ring", range = 52, width = 2.5 }, delay = 1.1, active = 1.3, jump = true, guard = "no", everyone = true, opening = 2.6, damage = 18 }
local function with(a: any, more: any): any
	local out = table.clone(a)
	for k, v in more do out[k] = v end
	return out
end

-- Group attacks
local sweep = { id = "TailSweep", hit = { kind = "sweep", range = 54, width = 2.2, turn = 360 }, delay = 1.2, active = 2, jump = true, guard = "no", everyone = true, opening = 2.4, damage = 18 }
local part = { id = "TwinFlames", hit = { kind = "circle", range = 0, radius = 12 }, aim = "pair", follow = 0, delay = 2, guard = "no", opening = 2, damage = 20 }
local chase = { id = "HuntTheFar", hit = { kind = "lane", range = 70, width = 4.5 }, aim = "far", travel = "lane", delay = 1.1, active = 0.5, opening = 2.6, damage = 20, leave = FIRE }

return {
	id = "EmberFox", name = "Ember Fox", element = "Fire", size = 3, walk = 15, near = 8, reach = 50, 
	health = { Challenger = { 950, 1120, 1670, 2090 }, Champion = { 880, 1080, 1720, 1950 }, Legend = { 820, 920, 1230, 1400 } },
	-- A dry meadow with a stone rim.
	ground = function(x: number, z: number): string return if (x - 15.5) ^ 2 + (z - 15.5) ^ 2 > 169 then "Stone" else "Grass" end,
	phases = {
		{ untilHealth = 0.66, hint = "guardians.EmberFox1", attacks = { pounce, dash, spin, kindle, feast }, champion = { with(dash, { id = "DoubleBack", count = 2, gap = 0.75, delay = 0.7 }) }, group = { sweep, chase } },
		{ untilHealth = 0.33, hint = "guardians.EmberFox2", attacks = { splitUp, pounce, kindle, feast, dash }, champion = { with(spin, { id = "EmberBurst", hit = { kind = "circle", range = 0, radius = 20, inner = 7 }, delay = 0.9 }) }, group = { part, sweep }, each = split },
		{ untilHealth = 0, hint = "guardians.EmberFox3", rest = 0.6, attacks = { with(dash, { count = 3, gap = 0.85, opening = 3 }), wildfire, splitUp, kindle, feast, with(pounce, { count = 3 }) }, champion = { with(kindle, { id = "Firestorm", aim = "every", follow = 0.5, count = 3, gap = 0.6, marks = nil, opening = 2, leave = { time = 5, dps = 5 } }) }, group = { chase, part }, each = split },
	},
}
