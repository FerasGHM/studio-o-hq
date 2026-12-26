--!strict
-- The 20 skills and 12 ultimates of the first version: who owns them, their job, and the tested
-- numbers. Owner: fight rules (stream 1). Shapes, travel, stun and the rest stay in rules/Moves.luau.
-- `set` holds the tested changes on top of rules/Moves.luau. NOT YET APPLIED there: stream 1 does it.
-- `new` skills have no move in rules/Moves.luau yet; sim/moves.luau has the tested version.
export type Skill = { id: string, name: string, element: string, tier: string, job: string, says: string, new: boolean?, set: { [string]: number } }
export type Ultimate = { id: string, name: string, element: string, tier: string, says: string }

local function skill(element: string, tier: string, id: string, name: string, job: string, says: string, set: { [string]: number }, new: boolean?): Skill
	return { id = id, name = name, element = element, tier = tier, job = job, says = says, set = set, new = new }
end
local function ult(element: string, tier: string, id: string, name: string, says: string): Ultimate
	return { id = id, name = name, element = element, tier = tier, says = says }
end

local Skills = {}
-- In each element: three basic skills in the order they are offered, then two advanced.
Skills.List = {
	skill("Fire", "basic", "EmberRush", "Ember Rush", "Rush", "A burning dash through the enemy", { startup = 0.35, cooldown = 9, damage = 8 }),
	skill("Fire", "basic", "FlareBurst", "Flare Burst", "Push", "A blast that knocks down and lights the ground", { startup = 0.35, cooldown = 7, damage = 12 }),
	skill("Fire", "basic", "Backdraft", "Backdraft", "Defend", "Stand ready: a hit on you is cancelled and knocks the attacker down", { startup = 0.1, active = 0.8, recovery = 0.2, cooldown = 5, energy = 14, damage = 13 }, true),
	skill("Fire", "advanced", "CinderKick", "Cinder Kick", "Launch", "A rising kick; in the air, a three-hit wheel", { cooldown = 12, damage = 5, recovery = 0.42 }),
	skill("Fire", "advanced", "CometDrive", "Comet Drive", "Break", "A long charge that breaks guard", { startup = 0.38, cooldown = 9, damage = 16 }),
	skill("Water", "basic", "TideWhip", "Tide Whip", "Pull", "A long whip that drags the enemy to you", { cooldown = 12, damage = 4.5 }),
	skill("Water", "basic", "Geyser", "Geyser", "Launch", "A water column that launches high", { startup = 0.35, cooldown = 6, damage = 11 }),
	skill("Water", "basic", "TideShell", "Tide Shell", "Defend", "A bubble that absorbs one hit of any size", { startup = 0.1, active = 0.8, recovery = 0.2, cooldown = 5, energy = 14, damage = 0 }, true),
	skill("Water", "advanced", "Slipstream", "Slipstream", "Rush", "A fast slide that attacks pass through", { startup = 0.12, recovery = 0.25, cooldown = 12, damage = 3 }),
	skill("Water", "advanced", "Undertow", "Undertow", "Break", "A low sweep that breaks guard and knocks down", { startup = 0.35, cooldown = 7, damage = 16 }),
	skill("Earth", "basic", "StoneShot", "Stone Shot", "Zone", "A thrown rock with a strong push", { cooldown = 9, damage = 6 }),
	skill("Earth", "basic", "Pillar", "Pillar", "Launch", "A stone pillar that launches high", { cooldown = 12, damage = 7.5 }),
	skill("Earth", "basic", "Bulwark", "Bulwark", "Defend", "A wall that blocks movement and projectiles", { cooldown = 8, damage = 6.5 }),
	skill("Earth", "advanced", "Quake", "Quake", "Break", "A slam around you that breaks guard", { startup = 0.4, cooldown = 9, damage = 17 }),
	skill("Earth", "advanced", "FaultLine", "Fault Line", "Zone", "A crack that runs forward and launches", { cooldown = 12, damage = 8.5 }),
	skill("Air", "basic", "GustPalm", "Gust Palm", "Push", "A quick palm that throws the enemy far", { cooldown = 8, damage = 5.5 }),
	skill("Air", "basic", "Skystep", "Skystep", "Launch", "A leap that carries you and the enemy up", { recovery = 0.25, cooldown = 11, damage = 4 }),
	skill("Air", "basic", "Deflect", "Deflect", "Defend", "Sends projectiles back and pushes attackers away", { startup = 0.1, active = 0.8, recovery = 0.05, cooldown = 4, energy = 14, damage = 0 }, true),
	skill("Air", "advanced", "Crescent", "Crescent", "Zone", "The fastest projectile in the game", { cooldown = 12, damage = 5 }),
	skill("Air", "advanced", "Downburst", "Downburst", "Break", "Slams an airborne enemy into the ground", { startup = 0.35, cooldown = 6, damage = 15 }),
} :: { Skill }

-- In each element: two basic ultimates, then the Guardian's.
Skills.Ultimates = {
	ult("Fire", "basic", "Inferno", "Inferno", "A wide cone of flame"),
	ult("Fire", "basic", "Sunfall", "Sunfall", "A small sun dropped on a point"),
	ult("Fire", "guardian", "Firebird", "Firebird", "Become a firebird and dive through the enemy"),
	ult("Water", "basic", "GreatWave", "Great Wave", "A wall of water down a wide lane"),
	ult("Water", "basic", "Abyss", "Abyss", "A whirlpool that lifts everyone in it"),
	ult("Water", "guardian", "Leviathan", "Leviathan", "A sea serpent drags the enemy down"),
	ult("Earth", "basic", "Upheaval", "Upheaval", "The ground around you erupts"),
	ult("Earth", "basic", "Mountainfall", "Mountainfall", "One enormous rock"),
	ult("Earth", "guardian", "Colossus", "Colossus", "A stone giant's fist comes down"),
	ult("Air", "basic", "Tempest", "Tempest", "A storm in front of you"),
	ult("Air", "basic", "Skybreaker", "Skybreaker", "Carry the enemy into the sky and throw them down"),
	ult("Air", "guardian", "StormEye", "Eye of the Storm", "A storm around you that throws everyone outward"),
} :: { Ultimate }

-- Damage of each hit in a strike chain: the first three, then the last.
Skills.Strikes = { Fire = { 4.6, 7.36 }, Water = { 4, 6.4 }, Earth = { 4.6, 7.4 }, Air = { 2.95, 4.72 } }

-- In the current build but not in the first version.
Skills.Cut = { "Firebomb", "SolarRing", "FrostLance", "Maelstrom", "BoulderCharge", "Cyclone", "Vacuum" }

Skills.ById = {} :: { [string]: Skill }
for _, s in Skills.List do Skills.ById[s.id] = s end
Skills.UltById = {} :: { [string]: Ultimate }
for _, u in Skills.Ultimates do Skills.UltById[u.id] = u end

-- Ids of one element and tier, in order. what: "skill" | "ult"
function Skills.of(what: string, element: string, tier: string): { string }
	local out = {}
	for _, s in (if what == "skill" then Skills.List else Skills.Ultimates) :: { any } do
		if s.element == element and s.tier == tier then table.insert(out, s.id) end
	end
	return out
end
return Skills
