--!strict
-- Which Guardian and level a player may fight, and what beating it gives. Pure; used by the lobby's
-- Guardian Gate, its screen and the fight's server. Owner: Guardian Fights (stream 10).
local Types = require("../../api/Types")
local Economy = require("../../economy/Economy")
local Pay = require("../Pay")
local Levels = {}
type P = Types.Profile

Levels.GUARDIANS = { "EmberFox", "FrostStag", "SandWyrm", "ThunderRoc" }
Levels.LEVELS = { "Challenger", "Champion", "Legend" }
Levels.TEAM = 4
-- The look won at each level, in the order of LEVELS.
Levels.LOOKS = {
	EmberFox = { "EmberPaw", "EmberFoxAura", "Foxfire" },
	FrostStag = { "FrostHoof", "FrostStagAura", "Shatter" },
	SandWyrm = { "Dune", "SandWyrmAura", "Sinkhole" },
	ThunderRoc = { "StormFeather", "ThunderRocAura", "Thunderclap" },
} :: { [string]: { string } }

-- "EmberFox:Legend", used in tickets, in the save and for the clear-time boards.
function Levels.key(guardian: string, level: string): string return guardian .. ":" .. level end
-- Guardian and level of a key; nil when there is no such fight.
function Levels.parse(key: string): (string?, string?)
	local guardian, level = string.match(key, "^(%w+):(%w+)$")
	if not guardian or not Levels.LOOKS[guardian] or not table.find(Levels.LEVELS, level :: string) then return nil, nil end
	return guardian, level
end

-- Challenger is open from the start; each other level opens by beating the one before it.
function Levels.open(p: P, guardian: string, level: string): boolean
	local n = table.find(Levels.LEVELS, level)
	if not n or not Levels.LOOKS[guardian] then return false end
	return n == 1 or p.guardians[Levels.key(guardian, Levels.LEVELS[n - 1])] ~= nil
end

export type Reward = { essence: number, look: string?, first: boolean, record: boolean, best: number }
-- Writes a clear into the save. The same for a solo clear and for every player of a group.
function Levels.clear(p: P, guardian: string, level: string, seconds: number): Reward
	local key = Levels.key(guardian, level)
	local before = p.guardians[key]
	local first = before == nil
	local look = Levels.LOOKS[guardian][table.find(Levels.LEVELS, level) :: number]
	local given = Economy.give(p, "look:" .. look)
	local essence = if first then (Pay.guardianFirst :: any)[level] else Pay.guardianAgain
	p.essence += essence
	local best = if before then math.min(before, seconds) else seconds
	p.guardians[key] = best
	return { essence = essence, look = if given then look else nil, first = first, record = not first and seconds < (before :: number), best = best }
end
return Levels
