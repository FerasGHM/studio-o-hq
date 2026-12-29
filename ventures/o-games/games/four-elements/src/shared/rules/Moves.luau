--!strict
-- How every move behaves: shape, travel, stun, push, lift. Times in seconds, distances in studs,
-- speeds in studs/s. The numbers that are tuned (startup, recovery, cooldown, energy, damage) are
-- in content/Skills and are filled in by Moves.refresh, so each number is written in one place.
-- A move's `air` table overrides fields when it is used off the ground.
local Skills = require("../content/Skills")
local Flags = require("../content/Flags") :: any
export type Shape = {
	kind: "cone" | "sphere" | "line" | "proj" | "none",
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
	react: { radius: number, power: number, at: string }?, -- at: self | front | hit | path | burst (when a stance is struck)
	hits: number?,
	air: { [string]: any }?,
	slam: boolean?, -- drives an airborne enemy into the ground
	float: number?, -- upward speed for both fighters when it lands on an airborne enemy
	ultimate: boolean?,
	defend: string?, -- a stance that answers a hit while it is active: counter | shell | deflect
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
local function chain(element: string, startup: number, range: number, gap: number, last: { [string]: any }): { Move }
	local out: { Move } = {}
	for i = 1, 4 do
		local m: any = {
			id = element .. "Strike" .. i, name = element .. " strike " .. i, element = element,
			startup = startup, active = 0.08, recovery = gap, cooldown = 0, energy = 0,
			damage = Skills.Strikes[element][1], stun = 0.55, push = 6, lift = 0, shape = cone(range, 60), travel = 14,
		}
		if i == 4 then
			m.damage = Skills.Strikes[element][2]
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
	Fire = chain("Fire", 0.12, 7, 0.17, { push = 38, lift = 16, knockdown = true, react = { radius = 4, power = 0.5, at = "front" } }),
	Water = chain("Water", 0.14, 10, 0.17, { push = -18, lift = 14, react = { radius = 5, power = 0.6, at = "front" } }),
	Earth = chain("Earth", 0.18, 7, 0.22, { push = 20, lift = 44, react = { radius = 4, power = 0.5, at = "front" } }),
	Air = chain("Air", 0.10, 8, 0.14, { push = 12, lift = 52, react = { radius = 6, power = 0.5, at = "front" } }),
}

-- A stance hits nobody by itself; Fight answers the blow that lands on it.
local none: Shape = { kind = "none", range = 0 }

Moves.Skills = {
	Fire = {
		{ id = "EmberRush", name = "Ember Rush", element = "Fire", active = 0.22,
			stun = 0.7, push = 16, lift = 10, shape = sphere(4, 5), travel = 78, react = { radius = 4, power = 0.7, at = "path" },
			air = { name = "Meteor Heel", lift = -95, slam = true, knockdown = true, damage = 11, rise = -70, travel = 40 } },
		{ id = "FlareBurst", name = "Flare Burst", element = "Fire", active = 0.12,
			stun = 0.6, push = 48, lift = 20, shape = cone(15, 38), knockdown = true, react = { radius = 8, power = 1, at = "front" },
			air = { name = "Flare Dive", shape = sphere(3, 9), push = 24 } },
		{ id = "Backdraft", name = "Backdraft", element = "Fire", active = 0.8,
			stun = 0.45, push = 30, lift = 16, shape = none, defend = "counter", knockdown = true },
		{ id = "CinderKick", name = "Cinder Kick", element = "Fire", active = 0.12,
			stun = 0.95, push = 4, lift = 58, shape = cone(8, 60), rise = 34,
			air = { name = "Cinder Wheel", hits = 3, damage = 4, lift = 18 } },
		{ id = "CometDrive", name = "Comet Drive", element = "Fire", active = 0.3,
			stun = 0.7, push = 52, lift = 22, shape = sphere(4, 5), travel = 125, knockdown = true, breaksGuard = true, react = { radius = 6, power = 1, at = "path" },
			air = { name = "Falling Comet", rise = -80, travel = 70, lift = -95, slam = true, push = 14 } },
	},
	Water = {
		{ id = "TideWhip", name = "Tide Whip", element = "Water", active = 0.1,
			stun = 0.75, push = -34, lift = 8, shape = line(24, 3), react = { radius = 5, power = 0.7, at = "hit" },
			air = { name = "Tide Hook", lift = 22, push = -40 } },
		{ id = "Geyser", name = "Geyser", element = "Water", active = 0.16,
			stun = 1, push = 0, lift = 64, shape = sphere(14, 6), react = { radius = 7, power = 1, at = "front" } },
		{ id = "TideShell", name = "Tide Shell", element = "Water", active = 0.8,
			stun = 0.45, push = 0, lift = 0, shape = none, defend = "shell", react = { radius = 6, power = 1, at = "burst" } },
		{ id = "Slipstream", name = "Slipstream", element = "Water", active = 0.26,
			stun = 0.6, push = 0, lift = 6, shape = sphere(2, 5), travel = 84, invulnerable = 0.3, react = { radius = 4, power = 0.8, at = "path" } },
		{ id = "Undertow", name = "Undertow", element = "Water", active = 0.12,
			stun = 0.6, push = 18, lift = -50, shape = cone(11, 60), knockdown = true, breaksGuard = true, react = { radius = 8, power = 1, at = "front" } },
	},
	Earth = {
		{ id = "StoneShot", name = "Stone Shot", element = "Earth", active = 0.05,
			stun = 0.6, push = 26, lift = 8, shape = proj(80, 3, 110), react = { radius = 4, power = 0.6, at = "hit" } },
		{ id = "Pillar", name = "Pillar", element = "Earth", active = 0.14,
			stun = 1, push = 2, lift = 66, shape = sphere(9, 5), react = { radius = 4, power = 1, at = "front" } },
		{ id = "Bulwark", name = "Bulwark", element = "Earth", active = 0.1,
			stun = 0.5, push = 24, lift = 14, shape = cone(8, 50), wall = true, react = { radius = 4, power = 1, at = "front" } },
		{ id = "Quake", name = "Quake", element = "Earth", active = 0.14,
			stun = 0.6, push = 20, lift = 30, shape = sphere(0, 15), knockdown = true, breaksGuard = true, react = { radius = 14, power = 1, at = "self" },
			air = { name = "Crater Drop", rise = -90, startup = 0.35 } },
		{ id = "FaultLine", name = "Fault Line", element = "Earth", active = 0.14,
			stun = 0.95, push = 6, lift = 52, shape = line(30, 3), react = { radius = 8, power = 0.9, at = "front" } },
	},
	Air = {
		{ id = "GustPalm", name = "Gust Palm", element = "Air", active = 0.1,
			stun = 0.9, push = 90, lift = 12, shape = cone(14, 40), react = { radius = 9, power = 0.8, at = "front" } },
		{ id = "Skystep", name = "Skystep", element = "Air", active = 0.2,
			stun = 0.7, push = 4, lift = 30, shape = sphere(3, 6), travel = 70, rise = 46 },
		{ id = "Deflect", name = "Deflect", element = "Air", active = 0.8,
			stun = 0.45, push = 0, lift = 0, shape = none, defend = "deflect" },
		{ id = "Crescent", name = "Crescent", element = "Air", active = 0.05,
			stun = 0.55, push = 16, lift = 10, shape = proj(75, 4, 140), react = { radius = 5, power = 0.6, at = "path" } },
		{ id = "Downburst", name = "Downburst", element = "Air", active = 0.12,
			stun = 0.6, push = 14, lift = -95, slam = true, shape = sphere(6, 8), knockdown = true, react = { radius = 9, power = 1, at = "front" } },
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

Moves.ById = {} :: { [string]: Move } -- skills and ultimates; strikes are not in it
for _, e in Moves.ELEMENTS do
	for _, m in Moves.Skills[e] do Moves.ById[m.id] = m end
	for _, m in Moves.Ultimates[e] do Moves.ById[m.id] = m end
end

local airCache: { [string]: Move } = {}
-- Lays the numbers of content/Skills over the moves. Call it again after changing them there.
function Moves.refresh()
	for _, s in Skills.List do
		for k, v in s.set do (Moves.ById[s.id] :: any)[k] = v end
	end
	for e, d in Skills.Strikes do
		for i, m in Moves.Strikes[e] do m.damage = if i == 4 then d[2] else d[1] end
	end
	table.clear(airCache)
end
Moves.refresh()
if Flags.onChange then Flags.onChange(Moves.refresh) end -- live settings can change a number while the server runs

-- How far ahead a move comes down when an enemy stands closer than its usual spot: on the nearest one
-- in front. nil = nobody stands that close, so it lands shape.range ahead. Fight uses it for the hit;
-- effects must use it too, or the picture and the hit are in different places.
function Moves.ahead(m: Move, x: number, z: number, fx: number, fz: number, foes: { { x: number, z: number } }): number?
	local s = m.shape
	if s.kind ~= "sphere" then return nil end
	local radius = s.radius or 4
	local gap = s.range - radius
	local out: number? = nil
	for _, o in foes do
		local dx, dz = o.x - x, o.z - z
		local along, side = dx * fx + dz * fz, math.abs(dx * fz - dz * fx)
		if along >= 0 and along < gap and side <= radius and (not out or along < out) then out = along end
	end
	return out
end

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
