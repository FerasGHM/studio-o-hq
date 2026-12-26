--!strict
-- The fastest clears of each Guardian and level. Written by the fight's server, read by the lobby.
-- A board is read from Roblox at most once a minute per server. Owner: Guardian Fights (stream 10).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Levels = require(game:GetService("ReplicatedStorage").Shared.content.Guardians.Levels)
local Times = {}
local SHOWN, KEEP = 10, 60
export type Row = { userId: number, name: string, seconds: number }
type Board = { rows: { Row }, at: number, reading: boolean }
local boards: { [string]: Board } = {}
local names: { [number]: string } = {}

-- Studio tests never touch the real boards.
local function store(key: string): OrderedDataStore
	return DataStoreService:GetOrderedDataStore((if RunService:IsStudio() then "guardian_test_" else "guardian_v1_") .. string.gsub(key, ":", "_"))
end
-- Keeps the player's best. Times are stored in thousandths, because these stores hold whole numbers only.
function Times.write(userId: number, guardian: string, level: string, seconds: number)
	local value = math.max(1, math.floor(seconds * 1000 + 0.5))
	for try = 1, 3 do
		local good, err = pcall(function()
			store(Levels.key(guardian, level)):UpdateAsync(tostring(userId), function(old: any) return if old and old <= value then nil else value end)
		end)
		if good then return end
		if try == 3 then warn("clear time not written", err) else task.wait(try * 2) end
	end
end

local function nameOf(userId: number): string
	if not names[userId] then
		local here = Players:GetPlayerByUserId(userId)
		local good, name = pcall(function() return if here then here.Name else Players:GetNameFromUserIdAsync(userId) end)
		if not good then return "?" end
		names[userId] = name
	end
	return names[userId]
end
-- The last known board while a new one is being read, or when Roblox does not answer.
function Times.read(guardian: string, level: string): { Row }
	local key = Levels.key(guardian, level)
	local b = boards[key] or { rows = {}, at = -math.huge, reading = false }
	boards[key] = b
	if b.reading or os.clock() - b.at < KEEP then return b.rows end
	b.reading, b.at = true, os.clock()
	local good, page = pcall(function() return store(key):GetSortedAsync(true, SHOWN):GetCurrentPage() end)
	if good then
		local rows = {}
		for _, e in page do
			local id = tonumber(e.key) or 0
			table.insert(rows, { userId = id, name = nameOf(id), seconds = e.value / 1000 })
		end
		b.rows = rows
	else
		warn("clear times not read", page)
	end
	b.reading = false
	return b.rows
end
return Times
