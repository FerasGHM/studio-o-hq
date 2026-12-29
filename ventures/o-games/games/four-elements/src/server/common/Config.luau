--!strict
-- Live settings, read from Roblox's own config service, so a mode can be switched off or a number
-- changed without publishing a new version. Two JSON configs on the Creator Hub:
--   modes    {"brawl": false}
--   numbers  {"Pay.win": 180, "Skills.Quake.damage": 16}
-- What may be changed, and how far, is in content/Flags. How to change one: tests/platform/README.md.
--
-- Modes and prices change at once. Fight numbers wait until nobody on this server is fighting, so
-- no fight ever changes under its players. If the service cannot be reached the last known settings
-- stay; a new server starts with the released ones and keeps trying.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(ReplicatedStorage.Shared.content.Flags)
local Config = {}
local EVERY = 60
local wantModes: { [string]: boolean } = table.clone(Flags.modes) :: any
local wantNumbers: { [string]: number } = {}
local snapshot: any = nil
local said = ""
local fighting: (Player) -> boolean = function() return false end
local started = false

function Config.on(mode: string): boolean return (Flags.modes :: any)[mode] == true end
-- The live value of one number, for code that has the path at hand. Reading the table does the same.
function Config.number(path: string, usual: number): number return Flags.numbers[path] or usual end

local function same(a: any, b: any): boolean
	for k, v in a do if b[k] ~= v then return false end end
	for k in b do if a[k] == nil then return false end end
	return true
end
local function anyFight(): boolean
	for _, p in Players:GetPlayers() do if fighting(p) then return true end end
	return false
end
-- Puts the wanted settings in force. `all`: fight numbers too, even though players are here.
local function settle(all: boolean)
	local numbers = {}
	for path, v in wantNumbers do if all or not Flags.FIGHT[Flags.root(path)] then numbers[path] = v end end
	if not all then for path, v in Flags.numbers do if Flags.FIGHT[Flags.root(path)] then numbers[path] = v end end end
	if same(numbers, Flags.numbers) and same(wantModes, Flags.modes) then return end
	Flags.apply(wantModes, numbers)
	-- The clients' copy: they predict fights and show prices with the same numbers.
	ReplicatedStorage:SetAttribute("Live", HttpService:JSONEncode({ modes = Flags.modes, numbers = numbers }))
end
-- For a fight that never empties: Brawl calls this between two scoring rounds.
function Config.settle() settle(true) end

local function take()
	local modes, numbers = snapshot:GetValue("modes"), snapshot:GetValue("numbers")
	local bad
	wantModes, wantNumbers, bad = Flags.check(modes, numbers)
	local text = table.concat(bad, "; ")
	if text ~= said then
		said = text
		if text ~= "" then warn("live settings refused:", text) end
	end
	settle(not anyFight())
end
local function read()
	if snapshot then
		snapshot:Refresh()
	else
		snapshot = game:GetService("ConfigService" :: any):GetConfigAsync()
		snapshot.UpdateAvailable:Connect(function()
			local good, err = pcall(read)
			if not good then warn("live settings", err) end
		end)
	end
	take()
end

-- `inFight`: whether a player is in a fight now.
function Config.start(inFight: ((Player) -> boolean)?)
	if started then return end
	started = true
	fighting = inFight or fighting
	task.spawn(function()
		while true do
			local good, err = pcall(read)
			if not good then warn("live settings could not be read:", err) end
			for _ = 1, EVERY do
				task.wait(1)
				if not anyFight() then settle(true) end
			end
		end
	end)
end
return Config
