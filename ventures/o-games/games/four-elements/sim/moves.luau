--!strict
-- The game's own move table plus the three launch skills that do not exist in code yet,
-- cut down to the 20 skills of the first version. Overrides come from config.moves.
local Base = require("../src/shared/Moves")
local C = require("./config")
export type Move = Base.Move & { defend: string? }
local M: any = {}
for k, v in Base :: any do M[k] = v end

local function stance(id: string, name: string, element: string, kind: string, damage: number, r: number?): any
	return { id = id, name = name, element = element, startup = 0.1, active = 0.8, recovery = 0.2, cooldown = 10, energy = 14,
		damage = damage, stun = 0, push = 0, lift = 0, shape = { kind = "none", range = 0 }, defend = kind,
		react = if r then { radius = r, power = 1, at = "self" } else nil }
end
local Backdraft = stance("Backdraft", "Backdraft", "Fire", "counter", 8)
local TideShell = stance("TideShell", "Tide Shell", "Water", "shell", 0, 6)
local Deflect = stance("Deflect", "Deflect", "Air", "deflect", 0)
for _, m in { Backdraft, TideShell, Deflect } do M.ById[m.id] = m end

M.Basic = {
	Fire = { "EmberRush", "FlareBurst", "Backdraft" }, Water = { "TideWhip", "Geyser", "TideShell" },
	Earth = { "StoneShot", "Pillar", "Bulwark" }, Air = { "GustPalm", "Skystep", "Deflect" },
}
M.Advanced = {
	Fire = { "CinderKick", "CometDrive" }, Water = { "Slipstream", "Undertow" },
	Earth = { "Quake", "FaultLine" }, Air = { "Crescent", "Downburst" },
}
M.BasicUlts = { Fire = { "Inferno", "Sunfall" }, Water = { "GreatWave", "Abyss" }, Earth = { "Upheaval", "Mountainfall" }, Air = { "Tempest", "Skybreaker" } }
M.GuardianUlt = { Fire = "Firebird", Water = "Leviathan", Earth = "Colossus", Air = "StormEye" }
M.Launch = {} -- all 20
for _, e in M.ELEMENTS do
	for _, id in M.Basic[e] do table.insert(M.Launch, id) end
	for _, id in M.Advanced[e] do table.insert(M.Launch, id) end
end
for _, e in M.ELEMENTS do for _, m in M.Strikes[e] do M.ById[m.id] = m end end
for id, over in C.moves do
	for k, v in over do
		if k == "id" then continue end
		M.ById[id][k] = v
	end
end
return M
