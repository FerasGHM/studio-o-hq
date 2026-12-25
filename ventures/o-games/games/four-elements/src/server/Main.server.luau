--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Brain = require(Shared.Brain)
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

local function spawnPlayer(p: Player): Model?
	p:LoadCharacterAsync()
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
local function botFor(d: Progress.Data, p: Player): (number, { string }, any)
	local base = if d.level < 4 then 1 elseif d.level < 10 then 2 elseif d.level < 20 then 3 else 4
	local level = math.clamp(base + math.clamp(streak[p] or 0, -1, 1), 1, 4)
	local pool = table.clone(Moves.ELEMENTS)
	rng:Shuffle(pool)
	local elements, loadout = {}, {}
	for i = 1, #d.elements do
		local e = pool[i]
		elements[i] = e
		local ids = {}
		for _, m in Moves.Skills[e] do table.insert(ids, m.id) end
		rng:Shuffle(ids)
		loadout[e] = { ids[1], ids[2], if d.level >= 3 then ids[3] else nil }
	end
	return level, elements, loadout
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
					streak[p] = if won then math.max(1, (streak[p] or 0) + 1) else math.min(-1, (streak[p] or 0) - 1)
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
		match:add({ player = a, model = ca, name = a.DisplayName }, da.elements, da.loadout, Progress.hasUltimate(da))
		if b then
			local db, cb = Data.get(b) :: Progress.Data, spawnPlayer(b)
			assert(cb, "no character")
			match:add({ player = b, model = cb, name = b.DisplayName }, db.elements, db.loadout, Progress.hasUltimate(db))
		else
			local level, elements, loadout = botFor(da, a)
			local model, name = Match.makeBot(level, elements, rng)
			match:add({ brain = Brain.new(level, function() return rng:NextNumber() end), model = model, name = name }, elements, loadout, level >= 2)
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
	return if d then { data = d, pending = Progress.pending(d) } else { choose = true }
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
	loadout = function(p, e, ids)
		local d = Data.get(p)
		if d and not matchOf[p] and type(e) == "string" and type(ids) == "table" and #ids <= 3 then Progress.setLoadout(d, e, ids) end
		return view(p)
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

-- Studio-only test controls, called from the command bar or test tools. Never exists in a live game.
if RunService:IsStudio() then
	local dev = Instance.new("BindableFunction")
	dev.Name = "Dev"
	dev.OnInvoke = function(what: string, value: any)
		local p = Players:GetPlayers()[1]
		local d, m = Data.get(p), matchOf[p]
		if what == "max" then -- everything unlocked; value = { element = { three skill ids } }
			local full = Progress.new("Fire")
			full.level = 18
			for _, e in Moves.ELEMENTS do Progress.unlockElement(full, e) end
			for _, e in Moves.ELEMENTS do for _, s in Moves.Skills[e] do Progress.unlockSkill(full, s.id) end end
			for e, ids in value or {} do Progress.setLoadout(full, e, ids) end
			Data.set(p, full)
			return true
		elseif what == "state" then
			if not m then return nil end
			local out = {}
			for i, f in m.fight.fighters do out[i] = { hp = f.hp, state = f.state, energy = f.energy, ult = f.ult, element = f.element, x = f.x, y = f.y, z = f.z, combo = f.comboHits } end
			return out
		elseif what == "dummy" and m then -- the bot stands still
			for _, e in m.entries do if e.brain then e.brain.input = function() return { moveX = 0, moveZ = 0, faceX = 0, faceZ = 0, guard = value == "guard" } end end end
			return true
		elseif what == "fill" and m then
			for _, f in m.fight.fighters do f.hp, f.energy, f.ult = 120, 100, 100; table.clear(f.cds) end
			return true
		elseif what == "hp" and m then
			for i, v in value do m.fight.fighters[i].hp = v end
			return true
		end
		return d
	end
	dev.Parent = game:GetService("ServerStorage")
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
