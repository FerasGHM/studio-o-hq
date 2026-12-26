--!strict
-- Player saves. One server at a time owns a save (ProfileStore's session lock), so two places can
-- never overwrite each other. If loading fails the player still plays, but nothing is kept, so a
-- bad load can never overwrite real progress. Rules about what a save holds: shared/economy/Profile.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Economy = require(Shared.economy.Economy)
local Net = require(Shared.api.Net)
local Profile = require(Shared.economy.Profile)
local Types = require(Shared.api.Types)
local ProfileStore = require(script.Parent.Parent.vendor.ProfileStore)

local Data = {}
local LOAD_LIMIT = 50 -- seconds before the player goes in without their save; a crashed server's lock takes 40 to clear
local store = ProfileStore.New("player_v3", {})
if RunService:IsStudio() then store = store.Mock end -- tests in Studio never touch real saves
type Slot = { session: any, data: Types.Profile?, safe: boolean }
local cache: { [Player]: Slot } = {}
local watchers: { (Player, Types.Profile) -> () } = {}

-- The first test version kept its saves here. Second value: false when it could not be read.
local function oldSave(p: Player): (any, boolean)
	for try = 1, 3 do
		local good, res = pcall(function() return DataStoreService:GetDataStore("progress_v1"):GetAsync("p_" .. p.UserId) end)
		if good then return res, true end
		task.wait(try)
	end
	return nil, false
end

function Data.load(p: Player)
	local slot: Slot = { session = nil, data = nil, safe = false }
	local from = os.clock()
	local session = store:StartSessionAsync("p_" .. p.UserId, { Cancel = function() return p.Parent ~= Players or os.clock() - from > LOAD_LIMIT end })
	if session then
		session:AddUserId(p.UserId)
		local saved = Profile.migrate(session.Data)
		local good = true
		if not saved and not RunService:IsStudio() then
			local old, read = oldSave(p)
			saved, good = Profile.migrate(old), read
		end
		if good then
			slot.session, slot.safe = session, true
			if saved then session.Data = saved; slot.data = saved end
		else
			session:EndSession() -- still empty, so the next visit looks for the old save again
		end
	end
	if p.Parent ~= Players then
		if slot.session then slot.session:EndSession() end
		return
	end
	if slot.session then
		slot.session.OnSessionEnd:Connect(function()
			-- Another server took over, or saving broke down: what happens here from now on is not kept.
			if cache[p] == slot then slot.safe = false; Data.push(p) end
		end)
	end
	if slot.data then
		local wrong = Profile.problems(slot.data)
		if wrong[1] then warn("save of", p.UserId, "has problems:", table.concat(wrong, ", ")) end
	end
	cache[p] = slot
end

function Data.loaded(p: Player): boolean return cache[p] ~= nil end
-- The live save. Read freely; change it only through Data.change. nil before the first element is chosen.
function Data.get(p: Player): Types.Profile? return if cache[p] then cache[p].data else nil end
-- False when the save could not be loaded: this visit is playable but not kept.
function Data.safe(p: Player): boolean return cache[p] ~= nil and cache[p].safe end

function Data.view(p: Player): Types.View
	local d = Data.get(p)
	return { data = if d then Profile.view(d) else nil, choose = d == nil, unsaved = not Data.safe(p) }
end
function Data.push(p: Player) if p.Parent then Net.Profile:FireClient(p, Data.view(p)) end end

function Data.create(p: Player, new: Types.Profile): boolean
	local slot = cache[p]
	if not slot or slot.data then return false end
	slot.data = new
	if slot.session then slot.session.Data = new end
	Data.changed(p)
	return true
end
-- The one way to change a save: Data.change(player, function(save) ... end). `fn` must not yield.
-- Returns what `fn` returns; the client is told afterwards.
function Data.change(p: Player, fn: (Types.Profile) -> ...any): ...any
	local d = Data.get(p)
	if not d then return nil end
	local out = table.pack(fn(d))
	Data.changed(p)
	return table.unpack(out, 1, out.n)
end
function Data.changed(p: Player)
	local d = Data.get(p)
	if d then for _, fn in watchers do task.spawn(fn, p, d) end end
	Data.push(p)
end
function Data.onChange(fn: (Player, Types.Profile) -> ()) table.insert(watchers, fn) end
-- Writes now instead of at the next autosave. For purchases and before a teleport.
function Data.save(p: Player) local s = cache[p]; if s and s.session and s.session:IsActive() then s.session:Save() end end
-- The saved copy last confirmed by Roblox, for receipts.
function Data.confirmed(p: Player): any local s = cache[p]; return if s and s.session then s.session.LastSavedData else nil end

-- Pays one finished match and counts it. Every battle mode ends here.
-- Stream 2 adds quests, the same-person rule and the suggested bot level.
function Data.finish(p: Player, r: Types.Result): Types.Paid
	local paid: Types.Paid = { essence = 0, lines = {}, quests = {}, fights = 0 }
	Data.change(p, function(d)
		if r.left then return end
		paid.essence = Economy.matchPay(d, r, {})
		if paid.essence > 0 then table.insert(paid.lines, { label = "match.pay", essence = paid.essence }) end
		d.essence += paid.essence
		d.boost = math.max(0, d.boost - r.seconds)
		d.fights += 1
		paid.fights = d.fights
	end)
	return paid
end

function Data.drop(p: Player)
	local s = cache[p]
	cache[p] = nil
	if s and s.session then s.session:EndSession() end
end
return Data
