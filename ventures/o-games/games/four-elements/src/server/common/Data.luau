--!strict
-- Player saves. One server at a time owns a save (ProfileStore's session lock), so two places can
-- never overwrite each other. If loading fails the player still plays, but nothing is kept, so a
-- bad load can never overwrite real progress. Rules about what a save holds: shared/economy/Profile.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Daily = require(Shared.economy.Daily)
local Economy = require(Shared.economy.Economy)
local Net = require(Shared.api.Net)
local Profile = require(Shared.economy.Profile)
local Rewards = require(Shared.economy.Rewards)
local Testing = require(Shared.content.Testing)
local Types = require(Shared.api.Types)
local Analytics = require(script.Parent.Analytics)
local Config = require(script.Parent.Config)
local ProfileStore = require(script.Parent.Parent.vendor.ProfileStore)

local Data = {}
local LOAD_LIMIT = 50 -- seconds before the player goes in without their save; a crashed server's lock takes 40 to clear
local store = ProfileStore.New("player_v3", {})
if RunService:IsStudio() then store = store.Mock end -- tests in Studio never touch real saves
Testing.start(game.GameId, RunService:IsStudio())
local SAVE_GAP = 10 -- seconds between two saves of one player outside the autosave; Roblox slows down anything under 6
type Slot = { session: any, data: Types.Profile?, safe: boolean, saved: number, due: boolean }
local cache: { [Player]: Slot } = {}
-- Saves this server has let go of whose last write is not confirmed yet, by user id. ProfileStore keeps
-- trying that write, but gives it up when the same player opens the save here again, so Data.load waits.
local closing: { [number]: any } = {}
local visits = 0
local watchers: { (Player, Types.Profile) -> () } = {}

-- What exists in this version, for the daily quests.
local function roll(n: number): number return math.random(n) end
local world: Daily.World = { on = Config.on, has = Daily.built }

-- The first test version kept its saves here. Second value: false when it could not be read.
local function oldSave(p: Player): (any, boolean)
	for try = 1, 3 do
		local good, res = pcall(function() return DataStoreService:GetDataStore("progress_v1"):GetAsync("p_" .. p.UserId) end)
		if good then return res, true end
		task.wait(try)
	end
	return nil, false
end

-- What to do when this server's hold on a save ends.
local function watch(p: Player, slot: Slot)
	local session, id, last = slot.session, p.UserId, nil :: any
	session.OnSessionEnd:Connect(function()
		last = Profile.copy(session.Data)
		closing[id] = session
		if cache[p] == slot then
			-- Another server took over: the player goes on with a copy, which is not kept.
			slot.safe = false
			if slot.data then slot.data = Profile.copy(slot.data) end
			Data.push(p)
		end
	end)
	session.OnAfterSave:Connect(function(saved: any)
		if last and closing[id] == session and (saved.visit ~= last.visit or Profile.same(saved, last)) then closing[id] = nil end
	end)
end

function Data.load(p: Player)
	local slot: Slot = { session = nil, data = nil, safe = false, saved = 0, due = false }
	local from = os.clock()
	local function over(): boolean return p.Parent ~= Players or os.clock() - from > LOAD_LIMIT end
	while closing[p.UserId] and not over() do task.wait(0.1) end
	local session: any = nil
	if closing[p.UserId] then warn("last visit of", p.UserId, "is still not saved") end
	repeat
		if closing[p.UserId] then break end
		-- It errors while this same server still holds the save, when a player rejoins very fast.
		local fine, res = pcall(function() return store:StartSessionAsync("p_" .. p.UserId, { Cancel = over }) end)
		if fine then session = res else warn("save of", p.UserId, "not opened yet:", res) end
		-- Nothing, without an error: a visit just before this one was still asking for the save, here or on another
		-- server. That passes. The wait lets this server notice first if it is the player who has moved on.
		if not session and not over() then task.wait(if fine then 2 else 1) end
	until session or ProfileStore.IsClosing or over()
	if session then
		session:AddUserId(p.UserId)
		-- A save that cannot be understood is left exactly as it is, and this visit is not kept.
		local good, saved = pcall(function() return Profile.migrate(Profile.copy(session.Data)) end)
		if not good then warn("save of", p.UserId, "cannot be read:", saved) end
		if good and not saved and not session.Data.fresh and not RunService:IsStudio() then
			local old, read = oldSave(p)
			good, saved = read, nil
			if read then
				good, saved = pcall(Profile.migrate, old)
				if not good then warn("old save of", p.UserId, "cannot be read:", saved) end
			end
		end
		if good then
			slot.session, slot.safe = session, true
			if saved then session.Data = saved; slot.data = saved end
			visits += 1
			session.Data.visit = game.JobId .. ":" .. visits -- tells this visit's writes from another server's
		else
			session:EndSession() -- unchanged, so the next visit tries again
		end
	end
	if slot.session then watch(p, slot) end
	if p.Parent ~= Players then
		if slot.session then slot.session:EndSession() end
		return
	end
	if slot.data then
		Daily.refresh(slot.data, os.time(), world, roll)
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
	local v = if d then Profile.view(d) else nil
	if v then v.botLevel = Economy.botLevel(d :: Types.Profile) end -- suggested in Versus PC
	return { data = v, choose = d == nil, unsaved = not Data.safe(p) }
end
function Data.push(p: Player) if p.Parent then Net.Profile:FireClient(p, Data.view(p)) end end

function Data.create(p: Player, new: Types.Profile): boolean
	local slot = cache[p]
	if not slot or slot.data then return false end
	Daily.refresh(new, os.time(), world, roll)
	slot.data = new
	if slot.session then
		(new :: any).visit = slot.session.Data.visit
		slot.session.Data = new
	end
	Data.changed(p)
	Data.saveSoon(p)
	return true
end
-- The private test version: this player's save becomes that of someone who has never played. False when that
-- cannot be done. `fresh` keeps the save of the first test version (progress_v1) from coming back.
function Data.startOver(p: Player): boolean
	local slot = cache[p]
	if not Testing.open or not slot or not slot.safe or not slot.data or not slot.session or not slot.session:IsActive() then return false end
	slot.data = nil
	slot.session.Data = { visit = slot.session.Data.visit, fresh = true }
	return true
end
-- The one way to change a save: Data.change(player, function(save) ... end). `fn` must not yield.
-- Returns what `fn` returns; the client is told afterwards. All or nothing: when `fn` fails, or leaves
-- something Roblox cannot store, the save goes back to what it was and the error is passed on.
function Data.change(p: Player, fn: (Types.Profile) -> ...any): ...any
	local d = Data.get(p)
	if not d then return nil end
	local before = Profile.copy(d)
	local out = table.pack(pcall(fn, d))
	local why = if out[1] then Profile.unstorable(d) else out[2]
	if why then
		table.clear(d :: any)
		for k, v in before do (d :: any)[k] = v end
		error("save not changed: " .. tostring(why), 2)
	end
	Data.changed(p)
	return table.unpack(out, 2, out.n)
end
function Data.changed(p: Player)
	local d = Data.get(p)
	if d then for _, fn in watchers do task.spawn(fn, p, d) end end
	Data.push(p)
end
function Data.onChange(fn: (Player, Types.Profile) -> ()) table.insert(watchers, fn) end
-- Writes now instead of at the next autosave. For purchases with Robux and before a teleport.
function Data.save(p: Player)
	local s = cache[p]
	if s and s.session and s.session:IsActive() then
		s.saved = os.clock()
		s.session:Save()
	end
end
-- Writes within SAVE_GAP seconds, so a server that crashes loses almost nothing. After anything earned or bought.
function Data.saveSoon(p: Player)
	local s = cache[p]
	if not s or s.due then return end
	s.due = true
	task.delay(math.max(0, s.saved + SAVE_GAP - os.clock()), function()
		s.due = false
		if cache[p] == s then Data.save(p) end
	end)
end
-- The saved copy last confirmed by Roblox, for receipts.
function Data.confirmed(p: Player): any local s = cache[p]; return if s and s.session then s.session.LastSavedData else nil end

-- The end of a match, a chapter or a Guardian Fight. Call once per player; each pays, counts, moves
-- the daily quests and saves. What they do is in shared/economy/Rewards.
local function settle(p: Player, fn: (Types.Profile) -> Types.Paid): Types.Paid
	local paid: Types.Paid = Data.change(p, function(d)
		Daily.refresh(d, os.time(), world, roll)
		return fn(d)
	end) or { essence = 0, lines = {}, quests = {}, fights = 0 }
	Data.saveSoon(p)
	return paid
end
-- Every battle mode ends here.
function Data.finish(p: Player, r: Types.Result): Types.Paid
	local paid = settle(p, function(d) return Rewards.match(d, r, os.time()) end)
	local d = Data.get(p)
	if d and r.botLevel ~= 0 then Analytics.match(p, d, r) end -- 0 = the still dummy
	return paid
end
-- A story chapter, cleared or not. Gives a temple's element, ultimate and second set by itself.
function Data.chapter(p: Player, chapter: Types.Chapter, effort: Rewards.Effort): Types.Paid
	return settle(p, function(d) return Rewards.chapter(d, { id = chapter.id, kind = chapter.kind, items = chapter.reward.items }, effort) end)
end
-- One attempt at a Guardian Fight, won or lost. `look` = the id of the look this Guardian and level give.
function Data.guardian(p: Player, id: string, level: string, effort: Rewards.Effort, look: string?): Types.Paid
	return settle(p, function(d) return Rewards.guardian(d, id, level, effort, look) end)
end

-- New quests at 00:00 UTC for players who are online then.
task.spawn(function()
	while true do
		task.wait(15)
		local now = os.time()
		for p, slot in cache do
			local d = slot.data
			if d and Daily.day(now) > d.quests.day and Daily.refresh(d, now, world, roll) then Data.changed(p) end
		end
	end
end)

function Data.drop(p: Player)
	local s = cache[p]
	cache[p] = nil
	if s and s.session then s.session:EndSession() end
end
return Data
