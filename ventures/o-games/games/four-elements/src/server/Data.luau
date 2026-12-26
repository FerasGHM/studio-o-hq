--!strict
-- Player progress. If loading fails the player still plays, but nothing is saved,
-- so a bad load can never overwrite real progress.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Progress = require(ReplicatedStorage.Shared.Progress)
local Data = {}
local cache: { [Player]: { data: Progress.Data?, safe: boolean } } = {}
local ok, store = pcall(function() return DataStoreService:GetDataStore("progress_v1") end)

local function key(p: Player): string return "p_" .. p.UserId end

function Data.load(p: Player): Progress.Data?
	local value: any, safe = nil, false
	if ok then
		for try = 1, 3 do
			local good, res = pcall(function() return (store :: DataStore):GetAsync(key(p)) end)
			if good then value, safe = if res then Progress.migrate(res) else nil, true; break end
			task.wait(try)
		end
	end
	if not p.Parent then return nil end
	cache[p] = { data = value, safe = safe }
	return value
end
function Data.get(p: Player): Progress.Data? return if cache[p] then cache[p].data else nil end
-- False when the save could not be loaded: this visit is playable but not kept.
function Data.safe(p: Player): boolean return cache[p] ~= nil and cache[p].safe end
function Data.set(p: Player, d: Progress.Data) if cache[p] then cache[p].data = d end end
function Data.save(p: Player)
	local c = cache[p]
	if not (c and c.safe and c.data) then return end
	local good, err = pcall(function() (store :: DataStore):UpdateAsync(key(p), function() return c.data end) end)
	if not good then warn("save failed", p.UserId, err) end
end
function Data.drop(p: Player) Data.save(p); cache[p] = nil end
return Data
