--!strict
-- The names of the Guardian Fights and the look each gives. Whether a level is open and what a clear pays:
-- economy/Rewards. Used by the lobby's Guardian Gate, its screen and the fight's server. Owner: Guardian Fights (stream 10).
local Levels = {}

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

function Levels.look(guardian: string, level: string): string return Levels.LOOKS[guardian][table.find(Levels.LEVELS, level) :: number] end
return Levels
