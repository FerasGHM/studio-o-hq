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
		table.insert(out, m)
	end
	return out
end

Moves.Strikes = {
	Fire = chain("Fire", 0.12, 3.7, 7, 0.17, { push = 38, lift = 16, knockdown = true, react = { radius = 4, power = 0.5, at = "front" } }),
	Water = chain("Water", 0.14, 3.6, 10, 0.17, { push = -18, lift = 14, react = { radius = 5, power = 0.6, at = "front" } }),
	Earth = chain("Earth", 0.18, 5.8, 7, 0.22, { push = 20, lift = 44, react = { radius = 4, power = 0.5, at = "front" } }),
	Air = chain("Air", 0.10, 3.2, 8, 0.14, { push = 12, lift = 52, react = { radius = 6, power = 0.5, at = "front" } }),
}

Moves.Skills = {
	Fire = {
		{ id = "EmberRush", name = "Ember Rush", element = "Fire", startup = 0.18, active = 0.22, recovery = 0.24, cooldown = 6, energy = 12,
			damage = 9, stun = 0.7, push = 16, lift = 10, shape = sphere(4, 5), travel = 78, react = { radius = 4, power = 0.7, at = "path" },
			air = { name = "Meteor Heel", lift = -60, knockdown = true, damage = 11, rise = -70, travel = 40 } },
		{ id = "FlareBurst", name = "Flare Burst", element = "Fire", startup = 0.26, active = 0.12, recovery = 0.3, cooldown = 8, energy = 16,
			damage = 11, stun = 0.6, push = 48, lift = 20, shape = cone(15, 38), knockdown = true, react = { radius = 8, power = 1, at = "front" },
			air = { name = "Flare Dive", shape = sphere(3, 9), push = 24 } },
		{ id = "CinderKick", name = "Cinder Kick", element = "Fire", startup = 0.15, active = 0.12, recovery = 0.34, cooldown = 7, energy = 12,
			damage = 8, stun = 0.95, push = 4, lift = 58, shape = cone(8, 60), rise = 34,
			air = { name = "Cinder Wheel", hits = 3, damage = 4, lift = 18 } },
		{ id = "Firebomb", name = "Firebomb", element = "Fire", startup = 0.3, active = 0.05, recovery = 0.26, cooldown = 9, energy = 18,
			damage = 10, stun = 0.5, push = 22, lift = 18, shape = proj(70, 4, 85), react = { radius = 10, power = 1, at = "hit" } },
	},
	Water = {
		{ id = "TideWhip", name = "Tide Whip", element = "Water", startup = 0.2, active = 0.1, recovery = 0.22, cooldown = 5, energy = 10,
			damage = 7, stun = 0.75, push = -34, lift = 8, shape = line(24, 3), react = { radius = 5, power = 0.7, at = "hit" },
			air = { name = "Tide Hook", lift = 22, push = -40 } },
		{ id = "Geyser", name = "Geyser", element = "Water", startup = 0.34, active = 0.16, recovery = 0.26, cooldown = 9, energy = 16,
			damage = 9, stun = 1, push = 0, lift = 64, shape = sphere(14, 6), react = { radius = 7, power = 1, at = "front" } },
		{ id = "Slipstream", name = "Slipstream", element = "Water", startup = 0.06, active = 0.26, recovery = 0.14, cooldown = 8, energy = 14,
			damage = 5, stun = 0.6, push = 0, lift = 6, shape = sphere(2, 5), travel = 84, invulnerable = 0.3, react = { radius = 4, power = 0.8, at = "path" } },
		{ id = "Undertow", name = "Undertow", element = "Water", startup = 0.28, active = 0.12, recovery = 0.34, cooldown = 10, energy = 18,
			damage = 13, stun = 0.6, push = 18, lift = -50, shape = cone(11, 60), knockdown = true, breaksGuard = true, react = { radius = 8, power = 1, at = "front" } },
	},
	Earth = {
		{ id = "StoneShot", name = "Stone Shot", element = "Earth", startup = 0.24, active = 0.05, recovery = 0.22, cooldown = 5, energy = 10,
			damage = 9, stun = 0.6, push = 26, lift = 8, shape = proj(80, 3, 110), react = { radius = 4, power = 0.6, at = "hit" } },
		{ id = "Pillar", name = "Pillar", element = "Earth", startup = 0.28, active = 0.14, recovery = 0.3, cooldown = 8, energy = 14,
			damage = 9, stun = 1, push = 2, lift = 66, shape = sphere(9, 5), react = { radius = 4, power = 1, at = "front" } },
		{ id = "Bulwark", name = "Bulwark", element = "Earth", startup = 0.16, active = 0.1, recovery = 0.18, cooldown = 10, energy = 14,
			damage = 5, stun = 0.5, push = 24, lift = 14, shape = cone(8, 50), wall = true, react = { radius = 4, power = 1, at = "front" } },
		{ id = "Quake", name = "Quake", element = "Earth", startup = 0.4, active = 0.14, recovery = 0.38, cooldown = 12, energy = 22,
			damage = 14, stun = 0.6, push = 20, lift = 30, shape = sphere(0, 15), knockdown = true, breaksGuard = true, react = { radius = 14, power = 1, at = "self" },
			air = { name = "Crater Drop", rise = -90, damage = 17, startup = 0.3 } },
	},
	Air = {
		{ id = "GustPalm", name = "Gust Palm", element = "Air", startup = 0.14, active = 0.1, recovery = 0.22, cooldown = 5, energy = 10,
			damage = 6, stun = 0.6, push = 62, lift = 12, shape = cone(14, 40), react = { radius = 9, power = 0.8, at = "front" } },
		{ id = "Cyclone", name = "Cyclone", element = "Air", startup = 0.24, active = 0.3, recovery = 0.28, cooldown = 9, energy = 16,
			damage = 3.4, hits = 3, stun = 0.9, push = -8, lift = 34, shape = sphere(5, 8), react = { radius = 10, power = 1, at = "front" } },
		{ id = "Skystep", name = "Skystep", element = "Air", startup = 0.07, active = 0.2, recovery = 0.12, cooldown = 6, energy = 12,
			damage = 5, stun = 0.7, push = 4, lift = 30, shape = sphere(3, 6), travel = 70, rise = 46 },
		{ id = "Crescent", name = "Crescent", element = "Air", startup = 0.18, active = 0.05, recovery = 0.18, cooldown = 6, energy = 12,
			damage = 7, stun = 0.55, push = 16, lift = 10, shape = proj(75, 4, 140), react = { radius = 5, power = 0.6, at = "path" } },
	},
} :: { [string]: { Move } }

Moves.Ultimates = {
	Fire = { id = "Inferno", name = "Inferno", element = "Fire", startup = 0.7, active = 0.6, recovery = 0.6, cooldown = 0, energy = 0, damage = 11, hits = 3,
		stun = 0.9, push = 26, lift = 24, shape = cone(30, 45), knockdown = true, breaksGuard = true, invulnerable = 0.7, react = { radius = 20, power = 1, at = "front" } },
	Water = { id = "GreatWave", name = "Great Wave", element = "Water", startup = 0.75, active = 0.6, recovery = 0.6, cooldown = 0, energy = 0, damage = 10, hits = 3,
		stun = 0.9, push = 40, lift = 20, shape = line(42, 13), knockdown = true, breaksGuard = true, invulnerable = 0.75, react = { radius = 22, power = 1, at = "front" } },
	Earth = { id = "Upheaval", name = "Upheaval", element = "Earth", startup = 0.85, active = 0.4, recovery = 0.7, cooldown = 0, energy = 0, damage = 34,
		stun = 1, push = 24, lift = 70, shape = sphere(0, 24), knockdown = true, breaksGuard = true, invulnerable = 0.85, react = { radius = 24, power = 1, at = "self" } },
	Air = { id = "Tempest", name = "Tempest", element = "Air", startup = 0.6, active = 0.9, recovery = 0.5, cooldown = 0, energy = 0, damage = 6, hits = 5,
		stun = 0.9, push = -10, lift = 30, shape = sphere(8, 18), knockdown = true, breaksGuard = true, invulnerable = 0.6, react = { radius = 24, power = 1, at = "front" } },
} :: { [string]: Move }

Moves.ById = {} :: { [string]: Move }
for _, e in Moves.ELEMENTS do
	for _, m in Moves.Skills[e] do Moves.ById[m.id] = m end
	Moves.ById[Moves.Ultimates[e].id] = Moves.Ultimates[e]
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
