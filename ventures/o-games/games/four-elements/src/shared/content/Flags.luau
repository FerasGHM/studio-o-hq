--!strict
-- Live settings: which parts of the game are on, and numbers changed since the last release.
-- Owner: platform (stream 3). Pure. The server's Config reads them from Roblox once a minute and
-- calls apply(); client/common/Platform does the same with what the server passes on.
--
-- Changed numbers are written INTO the content tables, so any code that reads a table when it needs
-- the number gets the live one. Code that builds something from a table rebuilds it in onChange.
--   "Pay.win"  "Prices.elements.2"  "Modes.duel.seconds"  "Modes.Queue.botsAfter"
--   "FightRules.ESCAPE_CD"  "Skills.Quake.damage"  "Skills.Strikes.Fire.1"  "Scaling.Legend.player.3"  "GuardianHealth.EmberFox.Legend.3"
local FightRules = require("./FightRules")
local GuardianHealth = require("./Guardians/Health")
local Modes = require("./Modes")
local Pay = require("./Pay")
local Prices = require("./Prices")
local Scaling = require("./Guardians/Scaling")
local Skills = require("./Skills")

local Flags = {
	-- story, guardian: off in the first version (Feras, 27 December 2026). With both off there is no door, quest or
	-- first step that leads there; everything they gave can be bought with Essence. The code stays.
	-- Bring them back here, with a release (and higher content/Prices), not by live settings: a server that has not read
	-- those yet would swap the day's story quest.
	-- removal: players who keep sending nonsense or floods are removed. The off switch in case it ever
	-- hits honest players. removalMoving: the same for impossible movement. Off until honest scores
	-- have been seen in real Roblox matches; impossible movement gains nothing either way.
	modes = { pc = true, duel = true, ["2v2"] = true, ["3v3"] = true, brawl = true, story = false, guardian = false, shop = true, removal = true, removalMoving = false },
	numbers = {} :: { [string]: number }, -- the changes in force now
}
type Numbers = { [string]: number }
type Slot = { at: { [any]: any }, key: any, usual: number, whole: boolean }

local ROOTS: { [string]: any } = { Pay = Pay, Prices = Prices, FightRules = FightRules, Scaling = Scaling, GuardianHealth = GuardianHealth, Modes = Modes, Skills = Skills }
-- These wait until nobody on the server is fighting.
Flags.FIGHT = { FightRules = true, Skills = true, Scaling = true, GuardianHealth = true, Modes = true }
-- Changing one of these needs new code or maps, not a new number.
local FIXED = { teams = true, size = true, grid = true, SETS = true, SKILL_SLOTS = true }
-- Shares of something: never above 1.
local SHARE = { pcSame = true, pcEasy = true, friend = true, vip = true, BLOCK_CHIP = true, REPEAT_STUN = true, LOW_HP = true, ReviveHealth = true, EveryoneShare = true }
-- Counts, wherever they stand in a path: "Scaling.Legend.revives.2".
local COUNTS = { knockouts = true, revives = true, groupAttacks = true, groupTurns = true }
-- The shortest warning before an attack lands may grow, never shrink.
local LEAST = { TELEGRAPH = true, TELEGRAPH_ULT = true, Telegraph = true }
local MOST = 4 -- a live number stays between a quarter of the released one and four times it

local slots: { [string]: Slot } = {}
local listeners: { () -> () } = {}
local usualModes = table.clone(Flags.modes)

function Flags.root(path: string): string return string.match(path, "^[^%.]+") or "" end

local function find(path: string): (Slot?, string?)
	if slots[path] then return slots[path] end
	local parts = string.split(path, ".")
	local at = ROOTS[parts[1]]
	if not at or #parts < 2 then return nil, "no such table" end
	local from = 2
	if parts[1] == "Modes" and Modes.ById[parts[2]] then at, from = Modes.ById[parts[2]], 3
	elseif parts[1] == "Skills" and parts[2] ~= "Strikes" then
		if not Skills.ById[parts[2]] then return nil, "no such skill" end
		at, from = Skills.ById[parts[2]].set, 3
	end
	if from > #parts then return nil, "names a table, not a number" end
	for i = from, #parts - 1 do
		at = at[tonumber(parts[i]) or parts[i]]
		if type(at) ~= "table" then return nil, "no such number" end
	end
	local key: any = tonumber(parts[#parts]) or parts[#parts]
	local usual = at[key]
	if type(usual) ~= "number" then return nil, "no such number" end
	if FIXED[key] then return nil, "cannot change without a release" end
	-- Essence, seconds and counts that are whole now stay whole.
	local root = parts[1]
	local whole = root == "Pay" or root == "Prices" or root == "Modes" or root == "GuardianHealth"
	for _, part in parts do whole = whole or COUNTS[part] == true end
	local slot = { at = at, key = key, usual = usual, whole = usual % 1 == 0 and whole }
	slots[path] = slot
	return slot
end

-- Why a number may not be used, or nil when it is fine.
local function wrong(slot: Slot, v: any): string?
	if type(v) ~= "number" or v ~= v then return "not a number" end
	local low, high = slot.usual / MOST, slot.usual * MOST
	if slot.usual == 0 then return "is 0 in the release, which a live setting cannot change" end
	if SHARE[slot.key] then high = math.min(high, 1) end
	if LEAST[slot.key] then low = slot.usual end
	if v < low or v > high then return string.format("%g is outside %g to %g", v, low, high) end
	if slot.whole and v % 1 ~= 0 then return "must be a whole number" end
	return nil
end

-- Sorts what came from outside into what can be used and what is refused, with the reason.
-- One bad entry never blocks the rest, so every server, old or new, ends up with the same settings.
function Flags.check(modes: any, numbers: any): ({ [string]: boolean }, Numbers, { string })
	local on, good, bad = table.clone(usualModes) :: any, {} :: Numbers, {}
	if modes ~= nil and type(modes) ~= "table" then table.insert(bad, "modes: not a table"); modes = nil end
	if numbers ~= nil and type(numbers) ~= "table" then table.insert(bad, "numbers: not a table"); numbers = nil end
	for name, v in modes or {} do
		if on[name] == nil then table.insert(bad, "modes." .. tostring(name) .. ": no such mode")
		elseif type(v) ~= "boolean" then table.insert(bad, "modes." .. name .. ": must be true or false")
		else on[name] = v end
	end
	local paths = {}
	for path in numbers or {} do
		if type(path) == "string" then table.insert(paths, path) else table.insert(bad, tostring(path) .. ": not a path") end
	end
	table.sort(paths)
	local taken: { [any]: { [any]: string } } = {}
	for _, path in paths do
		local slot, why = find(path)
		if slot then
			why = wrong(slot, numbers[path])
			local mine = taken[slot.at] or {}
			taken[slot.at] = mine
			if not why and mine[slot.key] then why = "is the same number as " .. mine[slot.key] end
			if not why then mine[slot.key] = path; good[path] = numbers[path] end
		end
		if why then table.insert(bad, path .. ": " .. why) end
	end
	-- A heavy attack must stay readable even when two separate changes combine.
	for id, s in Skills.ById do
		local function now(key: string): number?
			local slot = find("Skills." .. id .. "." .. key)
			return if slot then good["Skills." .. id .. "." .. key] or slot.usual else nil
		end
		local damage, startup = now("damage"), now("startup")
		local changed = good["Skills." .. id .. ".damage"] or good["Skills." .. id .. ".startup"]
		if changed and s.job ~= "Defend" and damage and startup and damage >= FightRules.MISS_RECOVERY_FROM and startup < FightRules.TELEGRAPH then
			good["Skills." .. id .. ".damage"], good["Skills." .. id .. ".startup"] = nil, nil
			table.insert(bad, "Skills." .. id .. ": would hit hard with too little warning")
		end
	end
	return on, good, bad
end

-- Makes checked settings the ones in force. A number no longer listed goes back to the released one.
function Flags.apply(modes: { [string]: boolean }, numbers: Numbers)
	for path in Flags.numbers do
		local s = slots[path]
		if s and numbers[path] == nil then s.at[s.key] = s.usual end
	end
	for path, v in numbers do
		local s = find(path)
		if s then s.at[s.key] = v end
	end
	Flags.numbers = table.clone(numbers)
	for name in usualModes do (Flags.modes :: any)[name] = modes[name] ~= false end
	for _, fn in listeners do
		local good, err = pcall(fn)
		if not good then warn("live settings", err) end
	end
end
-- Runs after every change. For code that keeps something built from the tables.
function Flags.onChange(fn: () -> ()) table.insert(listeners, fn) end
return Flags
