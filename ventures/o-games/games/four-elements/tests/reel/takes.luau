--!strict
-- What is filmed. Each take is one fight or part of one; the fighters do what `plan` says through the same
-- buttons a player has, and the rules decide what comes of it: nobody gets extra energy, health or damage.
-- No take is longer than 27 s: Studio records 30 at most.
-- A take begins like the middle of a match (full ultimate, some health gone), which any real match can reach.
-- Steps of a plan:
--   { "wait", s }          stands ready              { "go", d }      walks up to d studs
--   { "strikes", n }       n strikes in a row        { "skill", id }  one skill (changes the set by itself)
--   { "chase" }            the dash after a launched opponent          { "ult" }
--   { "guard", s }         { "circle", s }           walks round the opponent
--   { "brain", level }     plays on by itself as the game's own computer opponent
export type Set = { skills: { string }, ult: string, lead: string }
export type Fighter = { lead: string, sets: { Set }, at: { number }, plan: { { any } }, hp: number?, ult: number? }
export type Take = { id: string, arena: string, round: number, seconds: number, view: string, fighters: { Fighter }, ring: boolean?, ko: boolean?, seed: number? }

local FIRE: Set = { skills = { "CometDrive", "CinderKick", "FlareBurst" }, ult = "Firebird", lead = "Fire" }
local WATER: Set = { skills = { "TideWhip", "Geyser", "Undertow" }, ult = "Leviathan", lead = "Water" }
local EARTH: Set = { skills = { "StoneShot", "Pillar", "Quake" }, ult = "Colossus", lead = "Earth" }
local AIR: Set = { skills = { "GustPalm", "Skystep", "Downburst" }, ult = "StormEye", lead = "Air" }
local BASE: { [string]: Set } = { Fire = FIRE, Water = WATER, Earth = EARTH, Air = AIR }
local function with(element: string, ult: string): Set
	local s = table.clone(BASE[element])
	s.ult = ult
	return s
end

local Takes: { Take } = {}
local function add(t: Take) table.insert(Takes, t) end

-- Every ultimate, each after a short exchange, in its element's own arena.
local HOME = { Fire = "EmberholdTerrace", Water = "TidewatchPools", Earth = "StonereachQuarry", Air = "SkyhavenGarden" }
local FOE = { Fire = "Earth", Water = "Fire", Earth = "Air", Air = "Water" }
for _, x in {
	{ "Fire", "Firebird", 3 }, { "Fire", "Sunfall", 3 }, { "Fire", "Inferno", 2 },
	{ "Water", "Leviathan", 3 }, { "Water", "GreatWave", 1 }, { "Water", "Abyss", 2 },
	{ "Earth", "Colossus", 3 }, { "Earth", "Mountainfall", 2 }, { "Earth", "Upheaval", 1 },
	{ "Air", "StormEye", 3 }, { "Air", "Tempest", 2 }, { "Air", "Skybreaker", 1 },
} :: { { any } } do
	add({ id = "ult-" .. x[2], arena = HOME[x[1]], round = x[3], seconds = 8.5, view = "low", fighters = {
		{ lead = x[1], sets = { with(x[1], x[2]) }, at = { -7, 14 }, ult = 100, plan = { { "wait", 0.7 }, { "go", 5 }, { "strikes", 2 }, { "ult" }, { "wait", 9 } } },
		{ lead = FOE[x[1]], sets = { BASE[FOE[x[1]]] }, at = { 7, 14 }, plan = { { "wait", 9 } } },
	} })
end

-- Two duels that go back and forth and end in a knockout.
add({ id = "duel-fire-water", arena = "EmberholdTerrace", round = 3, seconds = 26, view = "side", ko = true, fighters = {
	{ lead = "Fire", sets = { FIRE, with("Air", "Tempest") }, at = { -11, 16 }, hp = 0.62, ult = 100, plan = {
		{ "wait", 1 }, { "go", 5 }, { "strikes", 3 }, { "skill", "CinderKick" }, { "chase" }, { "strikes", 3 },
		{ "wait", 0.8 }, { "go", 9 }, { "skill", "CometDrive" }, { "wait", 2.4 },
		{ "go", 5 }, { "strikes", 3 }, { "skill", "GustPalm" }, { "wait", 0.3 }, { "go", 6 }, { "ult" }, { "brain", 8 },
	} },
	{ lead = "Water", sets = { WATER }, at = { 11, 16 }, hp = 0.6, ult = 100, plan = {
		{ "wait", 2.3 }, { "skill", "TideWhip" }, { "strikes", 2 }, { "ult" }, { "wait", 20 },
	} },
} })
add({ id = "duel-earth-air", arena = "SkyhavenGarden", round = 3, seconds = 26, view = "side", ko = true, fighters = {
	{ lead = "Earth", sets = { EARTH, with("Fire", "Sunfall") }, at = { -11, 12 }, hp = 0.62, ult = 100, plan = {
		{ "wait", 1 }, { "skill", "StoneShot" }, { "go", 6 }, { "strikes", 3 }, { "skill", "Pillar" }, { "chase" }, { "strikes", 3 },
		{ "wait", 2.6 }, { "go", 6 }, { "skill", "Quake" }, { "wait", 1 }, { "go", 6 }, { "ult" }, { "brain", 8 },
	} },
	{ lead = "Air", sets = { AIR }, at = { 11, 12 }, hp = 0.6, ult = 100, plan = {
		{ "wait", 2.4 }, { "skill", "GustPalm" }, { "go", 5 }, { "strikes", 2 }, { "ult" }, { "wait", 20 },
	} },
} })

-- Nobody tells these what to do: the game's strongest computer players.
for i, x in { { "PlazaRing", FIRE, EARTH, WATER, AIR }, { "TidewatchPools", AIR, WATER, FIRE, EARTH }, { "StonereachQuarry", EARTH, FIRE, AIR, WATER } } :: { { any } } do
	add({ id = "free-" .. i, arena = x[1], round = 3, seconds = 26, view = ({ "back", "side", "low" })[i], seed = 10 + i, ko = true, fighters = {
		{ lead = x[2].lead, sets = { x[2], x[3] }, at = { -12, 0 }, ult = 60, plan = { { "brain", 8 } } },
		{ lead = x[4].lead, sets = { x[4], x[5] }, at = { 12, 0 }, ult = 50, plan = { { "brain", 7 } } },
	} })
end

-- Twelve at once.
for i, view in { "back", "crane" } do
	local list: { Fighter } = {}
	for n = 1, 12 do
		local e = ({ "Fire", "Water", "Earth", "Air" })[(n - 1) % 4 + 1]
		local u = ({ Fire = { "Inferno", "Sunfall", "Firebird" }, Water = { "GreatWave", "Abyss", "Leviathan" }, Earth = { "Upheaval", "Mountainfall", "Colossus" }, Air = { "Tempest", "Skybreaker", "StormEye" } } :: any)[e][(n - 1) // 4 + 1]
		local a = n * 2.39996
		table.insert(list, { lead = e, sets = { with(e, u) }, at = { math.cos(a) * (10 + n * 1.6), math.sin(a) * (10 + n * 1.6) }, ult = 40 + (n * 37) % 60, plan = { { "brain", 6 + n % 3 } } })
	end
	add({ id = "brawl-" .. view, arena = "TheCrossing", round = 1, seconds = 26, view = view, ring = true, seed = 20 + i, fighters = list })
end

-- The places: two stand ready, the view goes slowly round them.
for _, x in { { "EmberholdTerrace", 3 }, { "TidewatchPools", 2 }, { "StonereachQuarry", 3 }, { "SkyhavenGarden", 1 }, { "PlazaRing", 2 } } :: { { any } } do
	add({ id = "place-" .. x[1], arena = x[1], round = x[2], seconds = 6, view = "orbit", fighters = {
		{ lead = "Fire", sets = { FIRE }, at = { -6, 8 }, plan = { { "wait", 9 } } },
		{ lead = "Water", sets = { WATER }, at = { 6, 8 }, plan = { { "wait", 9 } } },
	} })
end
return Takes
