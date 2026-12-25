--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Brain = require(Shared.Brain)
local Lesson = require(Shared.Lesson)
local Moves = require(Shared.Moves)
local Net = require(Shared.Net)
local Progress = require(Shared.Progress)
local Data = require(script.Parent.Data)
local Match = require(script.Parent.Match)
local World = require(script.Parent.World)

local SLOTS = 8
local slots: { [number]: any } = {}
local arenas: { [number]: { Model | Vector3 } } = {}
local matchOf: { [Player]: any } = {}
local streak: { [Player]: number } = {}
local waiting: Player? = nil
local rng = Random.new()

local function freeSlot(): number?
	for i = 1, SLOTS do if not slots[i] then return i end end
	return nil
end
local function originOf(i: number): Vector3
	if not arenas[i] then
		local m, o = World.build(i)
		arenas[i] = { m, o }
	end
	return arenas[i][2] :: Vector3
end

-- Roblox's avatar service can stall. Wait a few seconds for the player's look, then fight in a plain one.
local looks: { [Player]: HumanoidDescription } = {}
local function lookOf(p: Player): HumanoidDescription
	if looks[p] then return looks[p] end
	task.spawn(function()
		local good, d = pcall(Players.GetHumanoidDescriptionFromUserIdAsync, Players, math.max(1, p.UserId))
		if good and d and p.Parent then looks[p] = d end
	end)
	local t = os.clock()
	while not looks[p] and os.clock() - t < 4 do task.wait(0.05) end
	if looks[p] then return looks[p] end
	local plain = Instance.new("HumanoidDescription")
	local skin = Color3.fromRGB(226, 176, 140)
	plain.HeadColor, plain.LeftArmColor, plain.RightArmColor = skin, skin, skin
	plain.TorsoColor = Color3.fromRGB(38, 120, 150)
	plain.LeftLegColor, plain.RightLegColor = Color3.fromRGB(44, 42, 54), Color3.fromRGB(44, 42, 54)
	return plain
end

local function spawnPlayer(p: Player): Model?
	p:LoadCharacterWithHumanoidDescriptionAsync(lookOf(p))
	local c = p.Character
	if not c then return nil end
	local hum = c:WaitForChild("Humanoid", 10) :: Humanoid?
	if not hum then return nil end
	hum.BreakJointsOnDeath = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	c:WaitForChild("HumanoidRootPart", 10)
	return c
end

-- The bot matches the player's kit size, and its skill follows their results.
local function botFor(d: Progress.Data, p: Player): (number, { string }, any, any)
	local base = if d.level < 4 then 1 elseif d.level < 10 then 2 elseif d.level < 20 then 3 else 4
	local level = math.clamp(base + math.clamp(streak[p] or 0, -1, 1), 1, 4)
	local pool = table.clone(Moves.ELEMENTS)
	rng:Shuffle(pool)
	local elements, loadout, ults = {}, {}, {}
	for i = 1, #d.elements do
		local e = pool[i]
		elements[i] = e
		local ids = {}
		for _, m in Moves.Skills[e] do table.insert(ids, m.id) end
		rng:Shuffle(ids)
		loadout[e] = { ids[1], ids[2], if d.level >= 3 then ids[3] else nil }
		ults[e] = Moves.Ultimates[e][if d.level >= 6 then rng:NextInteger(1, 3) else 1].id
	end
	return level, elements, loadout, ults
end

local function finish(slot: number)
	return function(match: any, winner: number)
		for i, e in match.entries do
			local p = e.player
			if p and p.Parent then
				local d = Data.get(p)
				if d then
					local won = winner == i
					local foe = match.entries[3 - i]
					local xp = Progress.reward(won, match.fight.fighters[i].stats, if foe.brain then foe.brain.level else 3)
					local levels = Progress.addXp(d, xp)
					-- The lesson fight is meant to be won, so it says nothing about skill.
					if not match.practice then streak[p] = if won then math.max(1, (streak[p] or 0) + 1) else math.min(-1, (streak[p] or 0) - 1) end
					Net.Match:FireClient(p, "end", { won = won, xp = xp, levels = levels, stats = match.fight.fighters[i].stats, data = d, pending = Progress.pending(d) })
					task.spawn(Data.save, p)
				end
			end
		end
		task.delay(3.5, function()
			for _, e in match.entries do
				if e.brain then e.model:Destroy() end
				if e.player and matchOf[e.player] == match then matchOf[e.player] = nil end
			end
			match:clean()
			slots[slot] = nil
		end)
	end
end

local function begin(a: Player, b: Player?)
	local slot = freeSlot()
	local da = Data.get(a)
	if not slot or not da then return false end
	local match = Match.new(originOf(slot), finish(slot))
	slots[slot] = match
	matchOf[a] = match
	if b then matchOf[b] = match end
	local good, err = pcall(function()
		local ca = spawnPlayer(a)
		assert(ca, "no character")
		match:add({ player = a, model = ca, name = a.DisplayName }, da.elements, da.loadout, da.ult, Progress.hasUltimate(da))
		if b then
			local db, cb = Data.get(b) :: Progress.Data, spawnPlayer(b)
			assert(cb, "no character")
			match:add({ player = b, model = cb, name = b.DisplayName }, db.elements, db.loadout, db.ult, Progress.hasUltimate(db))
		else
			local level, elements, loadout, ults = botFor(da, a)
			local model, name = Match.makeBot(level, elements, rng)
			local brain = Brain.new(level, function() return rng:NextNumber() end)
			match:add({ brain = brain, model = model, name = name }, elements, loadout, ults, level >= 2)
			local due = Lesson.due(da)
			if due then
				if due == "fight" then brain.p = Brain.Gentle; match.practice = true end
				brain.drill = "stand"
				match.lesson = Lesson.new(due, 1, brain)
				match.onLearned = function(kind: string)
					da.learned = da.learned or {}
					;(da.learned :: any)[kind] = true
					task.spawn(Data.save, a)
				end
			end
		end
	end)
	if not good then
		warn("match failed to start:", err)
		for _, e in match.entries do if e.brain then e.model:Destroy() end end
		slots[slot] = nil
		matchOf[a] = nil
		if b then matchOf[b] = nil end
		return false
	end
	match:start()
	return true
end

Net.Press.OnServerEvent:Connect(function(p, kind, value)
	local m = matchOf[p]
	if m then m:press(p, kind, value) end
end)
Net.Steer.OnServerEvent:Connect(function(p, mx, mz, fx, fz)
	local m = matchOf[p]
	if m then m:steer(p, mx, mz, fx, fz) end
end)

local function view(p: Player): any
	local d = Data.get(p)
	return if d then { data = d, pending = Progress.pending(d), unsaved = not Data.safe(p) } else { choose = true, unsaved = not Data.safe(p) }
end
local actions: { [string]: (Player, any, any) -> any } = {
	hello = function(p) return view(p) end,
	choose = function(p, e)
		if Data.get(p) or type(e) ~= "string" or not Moves.Skills[e] then return view(p) end
		Data.set(p, Progress.new(e))
		return view(p)
	end,
	element = function(p, e)
		local d = Data.get(p)
		if d and not matchOf[p] and type(e) == "string" then Progress.unlockElement(d, e) end
		return view(p)
	end,
	skill = function(p, id)
		local d = Data.get(p)
		if d and not matchOf[p] and type(id) == "string" then Progress.unlockSkill(d, id) end
		return view(p)
	end,
	ultimate = function(p, id)
		local d = Data.get(p)
		if d and not matchOf[p] and type(id) == "string" then Progress.unlockUltimate(d, id) end
		return view(p)
	end,
	equip = function(p, id)
		local d = Data.get(p)
		if d and not matchOf[p] and type(id) == "string" then Progress.setUltimate(d, id) end
		return view(p)
	end,
	loadout = function(p, e, ids)
		local d = Data.get(p)
		if d and not matchOf[p] and type(e) == "string" and type(ids) == "table" and #ids <= 3 then Progress.setLoadout(d, e, ids) end
		return view(p)
	end,
	-- Sound and camera motion choices travel with the player from phone to tablet.
	mute = function(p, kind, on)
		local d = Data.get(p)
		if not d or (kind ~= "music" and kind ~= "sound" and kind ~= "motion") then return false end
		d.mute = d.mute or {}
		;(d.mute :: any)[kind] = if on == true then true else nil
		return true
	end,
	bot = function(p)
		if matchOf[p] then return false end
		if waiting == p then waiting = nil end
		return begin(p, nil)
	end,
	duel = function(p)
		if matchOf[p] or not Data.get(p) then return false end
		local other = waiting
		if other and other ~= p and other.Parent and not matchOf[other] then
			waiting = nil
			return begin(other, p)
		end
		waiting = p
		return "waiting"
	end,
}
local busy: { [Player]: boolean } = {}
Net.Action.OnServerInvoke = function(p, name, a, b)
	local fn = type(name) == "string" and actions[name]
	if not fn or busy[p] then return false end
	busy[p] = true
	local good, res = pcall(fn, p, a, b)
	busy[p] = nil
	if not good then warn("action failed", name, res); return false end
	return res
end

local loaded: { [Player]: boolean } = {}
actions.hello = function(p)
	local until_ = os.clock() + 12
	while not loaded[p] and p.Parent and os.clock() < until_ do task.wait(0.1) end
	return view(p)
end
local function join(p: Player)
	Data.load(p)
	loaded[p] = true
end
Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do task.spawn(join, p) end
Players.PlayerRemoving:Connect(function(p)
	if waiting == p then waiting = nil end
	local m = matchOf[p]
	matchOf[p], busy[p], loaded[p], streak[p] = nil, nil, nil, nil
	looks[p] = nil
	if m and not m.over then
		for i, e in m.entries do
			if e.player == p then m.over = true; m.onEnd(m, 3 - i) end
		end
	end
	Data.drop(p)
end)
game:BindToClose(function()
	for _, p in Players:GetPlayers() do task.spawn(Data.save, p) end
	task.wait(if RunService:IsStudio() then 0.5 else 4)
end)

-- Test controls exist only in builds made from test.project.json, never in the release build.
local dev = script.Parent:FindFirstChild("Dev")
if dev and RunService:IsStudio() then
	(require(dev) :: any)({ Data = Data, matchOf = matchOf })
end

originOf(1)
RunService.Heartbeat:Connect(function(dt)
	for _, m in slots do
		local good, err = pcall(m.step, m, dt)
		if not good then
			warn("match error:", err)
			if not m.over then m.over = true; m.onEnd(m, 0) end
		end
	end
end)
