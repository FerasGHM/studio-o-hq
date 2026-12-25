--!strict
-- All move data. Times in seconds, distances in studs, speeds in studs/s.
-- A move's `air` table overrides fields when it is used off the ground.
export type Shape = {
	kind: "cone" | "sphere" | "line" | "proj",
	range: number,
	angle: number?, -- cone half-angle, degrees
	width: number?, -- line half-width
	radius: number?, -- sphere / projectile radius
	speed: number?, -- projectile speed
}
export type Move = {
	id: string, name: string, element: string,
	startup: number, active: number, recovery: number,
	cooldown: number, energy: number, damage: number,
	stun: number, push: number, lift: number,
	shape: Shape,
	travel: number?, -- forward burst speed for the user
	rise: number?, -- upward speed for the user
	invulnerable: number?, -- seconds from the start of the move
	breaksGuard: boolean?, knockdown: boolean?, wall: boolean?,
	react: { radius: number, power: number, at: string }?, -- at: self | front | hit | path
	hits: number?,
	air: { [string]: any }?,
	slam: boolean?, -- drives an airborne enemy into the ground
	float: number?, -- upward speed for both fighters when it lands on an airborne enemy
	ultimate: boolean?,
	cine: { time: number, beats: { number } }?, -- a landed ultimate holds both fighters; each beat hurts
}

local Moves = {}
Moves.ELEMENTS = { "Fire", "Water", "Earth", "Air" }

local function cone(range: number, angle: number): Shape
	return { kind = "cone", range = range, angle = angle }
end
local function sphere(range: number, radius: number): Shape
	return { kind = "sphere", range = range, radius = radius }
end
local function line(range: number, width: number): Shape
	return { kind = "line", range = range, width = width }
end
local function proj(range: number, radius: number, speed: number): Shape
	return { kind = "proj", range = range, radius = radius, speed = speed }
end

-- Four-hit strike chains. Each element has its own rhythm; the last hit ends the string.
local function chain(element: string, startup: number, damage: number, range: number, gap: number, last: { [string]: any }): { Move }
	local out: { Move } = {}
	for i = 1, 4 do
		local m: any = {
			id = element .. "Strike" .. i, name = element .. " strike " .. i, element = element,
			startup = startup, active = 0.08, recovery = gap, cooldown = 0, energy = 0,
			damage = damage, stun = 0.55, push = 6, lift = 0, shape = cone(range, 60), travel = 14,
		}
		if i == 4 then
			m.damage = damage * 1.6
			m.recovery = gap + 0.28
			for k, v in last do m[k] = v end
		end
		-- In the air, strikes carry both fighters until the last one drives the enemy down.
		m.air = if i == 4
			then { lift = -95, push = 10, knockdown = true, slam = true, travel = 8 }
			else { lift = 0, push = 0, travel = 8, float = math.min(48, 98 * (startup + 0.08 + gap)) }
		table.insert(out, m)
	end
	return out
end

Moves.Strikes = {
	Fire = chain("Fire", 0.12, 4.4, 7, 0.17, { push = 38, lift = 16, knockdown = true, react = { radius = 4, power = 0.5, at = "front" } }),
	Water = chain("Water", 0.14, 3.45, 10, 0.17, { push = -18, lift = 14, react = { radius = 5, power = 0.6, at = "front" } }),
	Earth = chain("Earth", 0.18, 6.0, 7, 0.22, { push = 20, lift = 44, react = { radius = 4, power = 0.5, at = "front" } }),
	Air = chain("Air", 0.10, 3.1, 8, 0.14, { push = 12, lift = 52, react = { radius = 6, power = 0.5, at = "front" } }),
}

Moves.Skills = {
	Fire = {
		{ id = "EmberRush", name = "Ember Rush", element = "Fire", startup = 0.18, active = 0.22, recovery = 0.24, cooldown = 6, energy = 12,
			damage = 10, stun = 0.7, push = 16, lift = 10, shape = sphere(4, 5), travel = 78, react = { radius = 4, power = 0.7, at = "path" },
			air = { name = "Meteor Heel", lift = -95, slam = true, knockdown = true, damage = 11, rise = -70, travel = 40 } },
		{ id = "FlareBurst", name = "Flare Burst", element = "Fire", startup = 0.36, active = 0.12, recovery = 0.3, cooldown = 8, energy = 16,
			damage = 11, stun = 0.6, push = 48, lift = 20, shape = cone(15, 38), knockdown = true, react = { radius = 8, power = 1, at = "front" },
			air = { name = "Flare Dive", shape = sphere(3, 9), push = 24 } },
		{ id = "CinderKick", name = "Cinder Kick", element = "Fire", startup = 0.15, active = 0.12, recovery = 0.34, cooldown = 7, energy = 12,
			damage = 9.5, stun = 0.95, push = 4, lift = 58, shape = cone(8, 60), rise = 34,
			air = { name = "Cinder Wheel", hits = 3, damage = 4, lift = 18 } },
		{ id = "Firebomb", name = "Firebomb", element = "Fire", startup = 0.38, active = 0.05, recovery = 0.26, cooldown = 9, energy = 18,
			damage = 10, stun = 0.5, push = 22, lift = 18, shape = proj(70, 4, 85), react = { radius = 10, power = 1, at = "hit" } },
		{ id = "SolarRing", name = "Solar Ring", element = "Fire", startup = 0.3, active = 0.16, recovery = 0.3, cooldown = 10, energy = 16,
			damage = 9, stun = 0.6, push = 40, lift = 26, shape = sphere(0, 11), knockdown = true, react = { radius = 10, power = 1, at = "self" } },
		{ id = "CometDrive", name = "Comet Drive", element = "Fire", startup = 0.46, active = 0.3, recovery = 0.4, cooldown = 12, energy = 22,
			damage = 13, stun = 0.7, push = 52, lift = 22, shape = sphere(4, 5), travel = 125, knockdown = true, breaksGuard = true, react = { radius = 6, power = 1, at = "path" },
			air = { name = "Falling Comet", rise = -80, travel = 70, lift = -95, slam = true, push = 14 } },
	},
	Water = {
		{ id = "TideWhip", name = "Tide Whip", element = "Water", startup = 0.2, active = 0.1, recovery = 0.22, cooldown = 5, energy = 10,
			damage = 7, stun = 0.75, push = -34, lift = 8, shape = line(24, 3), react = { radius = 5, power = 0.7, at = "hit" },
			air = { name = "Tide Hook", lift = 22, push = -40 } },
		{ id = "Geyser", name = "Geyser", element = "Water", startup = 0.4, active = 0.16, recovery = 0.26, cooldown = 9, energy = 16,
			damage = 9, stun = 1, push = 0, lift = 64, shape = sphere(14, 6), react = { radius = 7, power = 1, at = "front" } },
		{ id = "Slipstream", name = "Slipstream", element = "Water", startup = 0.06, active = 0.26, recovery = 0.14, cooldown = 8, energy = 14,
			damage = 5, stun = 0.6, push = 0, lift = 6, shape = sphere(2, 5), travel = 84, invulnerable = 0.3, react = { radius = 4, power = 0.8, at = "path" } },
		{ id = "Undertow", name = "Undertow", element = "Water", startup = 0.38, active = 0.12, recovery = 0.34, cooldown = 10, energy = 18,
			damage = 13, stun = 0.6, push = 18, lift = -50, shape = cone(11, 60), knockdown = true, breaksGuard = true, react = { radius = 8, power = 1, at = "front" } },
		{ id = "FrostLance", name = "Frost Lance", element = "Water", startup = 0.22, active = 0.05, recovery = 0.24, cooldown = 8, energy = 14,
			damage = 7, stun = 1.05, push = 6, lift = 6, shape = proj(75, 3, 125), react = { radius = 4, power = 0.7, at = "hit" } },
		{ id = "Maelstrom", name = "Maelstrom", element = "Water", startup = 0.38, active = 0.6, recovery = 0.3, cooldown = 12, energy = 20,
			damage = 3.2, hits = 4, stun = 0.8, push = -14, lift = 12, shape = sphere(7, 9), react = { radius = 9, power = 1, at = "front" },
			air = { name = "Falling Tide", hits = 1, active = 0.2, damage = 11, lift = -95, slam = true, knockdown = true, push = 10 } },
	},
	Earth = {
		{ id = "StoneShot", name = "Stone Shot", element = "Earth", startup = 0.24, active = 0.05, recovery = 0.22, cooldown = 5, energy = 10,
			damage = 9, stun = 0.6, push = 26, lift = 8, shape = proj(80, 3, 110), react = { radius = 4, power = 0.6, at = "hit" } },
		{ id = "Pillar", name = "Pillar", element = "Earth", startup = 0.35, active = 0.14, recovery = 0.3, cooldown = 8, energy = 14,
			damage = 9, stun = 1, push = 2, lift = 66, shape = sphere(9, 5), react = { radius = 4, power = 1, at = "front" } },
		{ id = "Bulwark", name = "Bulwark", element = "Earth", startup = 0.16, active = 0.1, recovery = 0.18, cooldown = 10, energy = 14,
			damage = 5, stun = 0.5, push = 24, lift = 14, shape = cone(8, 50), wall = true, react = { radius = 4, power = 1, at = "front" } },
		{ id = "Quake", name = "Quake", element = "Earth", startup = 0.5, active = 0.14, recovery = 0.38, cooldown = 12, energy = 22,
			damage = 14, stun = 0.6, push = 20, lift = 30, shape = sphere(0, 15), knockdown = true, breaksGuard = true, react = { radius = 14, power = 1, at = "self" },
			air = { name = "Crater Drop", rise = -90, damage = 17, startup = 0.3 } },
		{ id = "FaultLine", name = "Fault Line", element = "Earth", startup = 0.38, active = 0.14, recovery = 0.32, cooldown = 9, energy = 16,
			damage = 10, stun = 0.95, push = 6, lift = 52, shape = line(30, 3), react = { radius = 8, power = 0.9, at = "front" } },
		{ id = "BoulderCharge", name = "Boulder Charge", element = "Earth", startup = 0.38, active = 0.32, recovery = 0.36, cooldown = 11, energy = 20,
			damage = 12, stun = 0.7, push = 58, lift = 18, shape = sphere(3, 5), travel = 74, knockdown = true, breaksGuard = true, react = { radius = 5, power = 0.8, at = "path" },
			air = { name = "Boulder Drop", rise = -85, travel = 30, lift = -95, slam = true, push = 12 } },
	},
	Air = {
		{ id = "GustPalm", name = "Gust Palm", element = "Air", startup = 0.14, active = 0.1, recovery = 0.22, cooldown = 5, energy = 10,
			damage = 6, stun = 0.6, push = 62, lift = 12, shape = cone(14, 40), react = { radius = 9, power = 0.8, at = "front" } },
		{ id = "Cyclone", name = "Cyclone", element = "Air", startup = 0.34, active = 0.3, recovery = 0.28, cooldown = 9, energy = 16,
			damage = 3.4, hits = 3, stun = 0.9, push = -8, lift = 34, shape = sphere(5, 8), react = { radius = 10, power = 1, at = "front" } },
		{ id = "Skystep", name = "Skystep", element = "Air", startup = 0.07, active = 0.2, recovery = 0.12, cooldown = 6, energy = 12,
			damage = 5, stun = 0.7, push = 4, lift = 30, shape = sphere(3, 6), travel = 70, rise = 46 },
		{ id = "Crescent", name = "Crescent", element = "Air", startup = 0.18, active = 0.05, recovery = 0.18, cooldown = 6, energy = 12,
			damage = 7, stun = 0.55, push = 16, lift = 10, shape = proj(75, 4, 140), react = { radius = 5, power = 0.6, at = "path" } },
		{ id = "Downburst", name = "Downburst", element = "Air", startup = 0.36, active = 0.12, recovery = 0.32, cooldown = 9, energy = 16,
			damage = 11, stun = 0.6, push = 14, lift = -95, slam = true, shape = sphere(6, 8), knockdown = true, react = { radius = 9, power = 1, at = "front" } },
		{ id = "Vacuum", name = "Vacuum", element = "Air", startup = 0.22, active = 0.14, recovery = 0.22, cooldown = 8, energy = 14,
			damage = 5, stun = 0.85, push = -52, lift = 20, shape = line(30, 5), react = { radius = 8, power = 0.8, at = "front" } },
	},
} :: { [string]: { Move } }

-- Three ultimates per element. One hit starts the scene; `damage` is the whole scene's.
local function ult(id: string, name: string, element: string, startup: number, active: number, recovery: number, damage: number, shape: Shape, time: number, beats: { number }, more: { [string]: any }): Move
	local m: any = {
		id = id, name = name, element = element, startup = startup, active = active, recovery = recovery, cooldown = 0, energy = 0, damage = damage,
		stun = 0.9, push = 30, lift = 24, shape = shape, knockdown = true, breaksGuard = true, invulnerable = startup, ultimate = true,
		cine = { time = time, beats = beats }, react = { radius = 22, power = 1, at = "front" },
	}
	for k, v in more do m[k] = v end
	return m
end

Moves.Ultimates = {
	Fire = {
		ult("Inferno", "Inferno", "Fire", 0.7, 0.4, 0.6, 32, cone(30, 45), 2.4, { 0.6, 1.1, 1.6, 2.2 }, {}),
		ult("Sunfall", "Sunfall", "Fire", 0.85, 0.3, 0.7, 37, sphere(16, 11), 2.8, { 1.9, 2.5 }, { push = 40 }),
		ult("Firebird", "Firebird", "Fire", 0.55, 0.45, 0.7, 30, sphere(4, 6), 2.6, { 0.4, 0.9, 1.4, 2.3 }, { travel = 110, lift = -95, push = 12, react = { radius = 18, power = 1, at = "path" } }),
	},
	Water = {
		ult("GreatWave", "Great Wave", "Water", 0.75, 0.4, 0.6, 31, line(42, 13), 2.4, { 0.7, 1.4, 2.1 }, { push = 44 }),
		ult("Leviathan", "Leviathan", "Water", 0.8, 0.35, 0.7, 36, sphere(15, 11), 2.9, { 0.8, 1.7, 2.6 }, { lift = -95, push = 10 }),
		ult("Abyss", "Abyss", "Water", 0.65, 0.4, 0.7, 31, sphere(0, 17), 2.7, { 0.6, 1.1, 1.6, 2.4 }, { lift = 60, push = 8, react = { radius = 20, power = 1, at = "self" } }),
	},
	Earth = {
		ult("Upheaval", "Upheaval", "Earth", 0.85, 0.4, 0.7, 33, sphere(0, 20), 2.4, { 0.6, 1.3, 2.1 }, { lift = 66, react = { radius = 24, power = 1, at = "self" } }),
		ult("Colossus", "Colossus", "Earth", 0.8, 0.35, 0.7, 34, sphere(13, 11), 2.8, { 0.8, 1.4, 2.4 }, { lift = -95, push = 10 }),
		ult("Mountainfall", "Mountainfall", "Earth", 0.95, 0.3, 0.75, 39, sphere(18, 11), 3, { 2.4 }, { push = 36 }),
	},
	Air = {
		ult("Tempest", "Tempest", "Air", 0.6, 0.5, 0.5, 29, sphere(8, 16), 2.5, { 0.4, 0.8, 1.2, 1.6, 2.2 }, { lift = 40, react = { radius = 24, power = 1, at = "front" } }),
		ult("Skybreaker", "Skybreaker", "Air", 0.55, 0.45, 0.7, 31, sphere(4, 6), 2.8, { 0.4, 1.3, 2.5 }, { travel = 110, lift = -95, push = 10, react = { radius = 18, power = 1, at = "path" } }),
		ult("StormEye", "Eye of the Storm", "Air", 0.75, 0.4, 0.7, 33, sphere(0, 18), 2.9, { 0.7, 1.2, 1.7, 2.6 }, { push = 50, react = { radius = 26, power = 1, at = "self" } }),
	},
} :: { [string]: { Move } }

Moves.ById = {} :: { [string]: Move }
for _, e in Moves.ELEMENTS do
	for _, m in Moves.Skills[e] do Moves.ById[m.id] = m end
	for _, m in Moves.Ultimates[e] do Moves.ById[m.id] = m end
end

-- The equipped ultimate for an element, or the first one.
function Moves.ultimate(element: string, equipped: { [string]: string }?): Move
	local m = equipped and Moves.ById[equipped[element]]
	return if m and m.ultimate and m.element == element then m else Moves.Ultimates[element][1]
end

local airCache: { [string]: Move } = {}
function Moves.resolve(m: Move, airborne: boolean): Move
	if not airborne or not m.air then return m end
	local hit = airCache[m.id]
	if hit then return hit end
	local c: any = table.clone(m)
	for k, v in m.air :: any do c[k] = v end
	airCache[m.id] = c
	return c
end

return Moves
