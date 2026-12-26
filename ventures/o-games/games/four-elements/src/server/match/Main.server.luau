--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Brain = require(Shared.rules.Brain)
local Lesson = require(Shared.rules.Lesson)
local Profile = require(Shared.economy.Profile)
local Net = require(Shared.api.Net)
local Skills = require(Shared.content.Skills)
local Types = require(Shared.api.Types)
local Moves = require(Shared.rules.Moves)
local Server = script.Parent.Parent
local Boot = require(Server.common.Boot)
local Data = require(Server.common.Data)
local Guard = require(Server.common.Guard)
local Actions = require(Server.common.Actions)
local Session = require(Server.fight.Session)
local World = require(Server.fight.World)

-- The Match place. For now it is also the whole playable game: home screen, fights against bots and
-- duels in one server, as in the first test version. Stream 4 replaces this with matches opened by
-- a Travel ticket, and the lobby takes over the home screen.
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

-- The bot brings as many sets as the player, and its skill follows their experience and results.
local function botFor(d: Types.Profile, p: Player): (number, Types.Kit)
	local base = if d.fights < 4 then 1 elseif d.fights < 15 then 2 elseif d.fights < 50 then 3 else 4
	local level = math.clamp(base + math.clamp(streak[p] or 0, -1, 1), 1, 4)
	local pool = table.clone(Profile.ELEMENTS)
	rng:Shuffle(pool)
	local sets: { Types.Set } = {}
	for i = 1, #Profile.kit(d).sets do
		local e = pool[i]
		local ids = {}
		for _, s in Skills.List do if s.element == e and Moves.ById[s.id] then table.insert(ids, s.id) end end
		rng:Shuffle(ids)
		sets[i] = { skills = { ids[1], ids[2], if d.fights >= 4 then ids[3] else nil }, ult = Moves.Ultimates[e][if d.fights >= 10 then rng:NextInteger(1, 3) else 1].id, lead = e, name = "" }
	end
	return level, { sets = sets }
end

local function resultFor(match: any, i: number, winner: number): Types.Result
	local me, f = match.entries[i], match.fight.fighters[i]
	local r: Types.Result = {
		mode = "pc", source = "pc", won = winner == me.team, left = me.left == true, seconds = match.fight.time, rivals = {}, friend = false,
		kos = 0, hitMinutes = 0, stats = f.stats, landed = {}, setsLanded = 0, used = {},
	}
	for _, e in match.entries do
		if e.team ~= me.team then
			if e.player then r.mode = "duel"; table.insert(r.rivals, e.player.UserId) else r.botLevel = e.brain.level end
		end
	end
	for _, s in me.kit.sets do for _, id in s.skills do table.insert(r.used, id) end; table.insert(r.used, s.ult) end
	return r
end

local function finish(slot: number)
	return function(match: any, winner: number)
		for i, e in match.entries do
			local p = e.player
			if p and p.Parent then
				local won = winner == e.team
				local paid = Data.finish(p, resultFor(match, i, winner))
				-- The lesson fight is meant to be won, so it says nothing about skill.
				if not match.practice then streak[p] = if won then math.max(1, (streak[p] or 0) + 1) else math.min(-1, (streak[p] or 0) - 1) end
				Net.Match:FireClient(p, "end", { won = won, paid = paid, stats = match.fight.fighters[i].stats })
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
	local match = Session.new(originOf(slot), finish(slot))
	slots[slot] = match
	matchOf[a] = match
	if b then matchOf[b] = match end
	local good, err = pcall(function()
		local ca = spawnPlayer(a)
		assert(ca, "no character")
		match:add({ player = a, model = ca, name = a.DisplayName }, 1, Profile.kit(da))
		if b then
			local db, cb = Data.get(b) :: Types.Profile, spawnPlayer(b)
			assert(cb, "no character")
			match:add({ player = b, model = cb, name = b.DisplayName }, 2, Profile.kit(db))
		else
			local level, kit = botFor(da, a)
			local model, name = Session.makeBot(level, { kit.sets[1].lead }, rng)
			local brain = Brain.new(level, function() return rng:NextNumber() end)
			match:add({ brain = brain, model = model, name = name }, 2, kit)
			local due = Lesson.due(da)
			if due then
				if due == "fight" then brain.p = Brain.Gentle; match.practice = true end
				brain.drill = "stand"
				match.lesson = Lesson.new(due, 1, brain)
				match.onLearned = function(kind: string)
					Data.change(a, function(d) d.learned[kind] = true end)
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

Guard.on("Press", function(p, kind, value)
	local m = matchOf[p]
	if m then m:press(p, kind, value) end
end)
Guard.on("Steer", function(p, mx, mz, fx, fz)
	local m = matchOf[p]
	if m then m:steer(p, mx, mz, fx, fz) end
end)

Actions.on("pc", function(p)
	if matchOf[p] or not Data.get(p) then return false end
	if waiting == p then waiting = nil end
	return begin(p, nil)
end)
-- Until stream 5's queue exists: two players in this server who both ask are put together.
Actions.on("play", function(p)
	if matchOf[p] or not Data.get(p) then return false end
	local other = waiting
	if other and other ~= p and other.Parent and not matchOf[other] then
		waiting = nil
		return begin(other, p)
	end
	waiting = p
	return "waiting"
end)
Actions.on("cancel", function(p)
	if waiting == p then waiting = nil end
	return true
end)

Boot.start({
	inFight = function(p) return matchOf[p] ~= nil end,
	leaving = function(p)
		if waiting == p then waiting = nil end
		local m = matchOf[p]
		matchOf[p], streak[p], looks[p] = nil, nil, nil
		if m and not m.over then
			local e = m:entryOf(p)
			if e then e.left = true end
			m.over = true
			m.onEnd(m, if e then 3 - e.team else 0)
		end
	end,
})

-- Test controls exist only in builds made from test.project.json, never in the release build.
local dev = Server:FindFirstChild("Dev")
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
