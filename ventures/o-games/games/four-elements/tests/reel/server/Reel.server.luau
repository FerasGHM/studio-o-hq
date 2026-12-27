--!nocheck
-- Studio only: stages the takes of takes.luau one after the other for a recording. README.md says how.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Server = if script.Parent:FindFirstChild("fight") then script.Parent else script.Parent.Parent.Parent.server -- Studio, or check.luau
local Shared = ReplicatedStorage.Shared
local Brain = require(Shared.rules.Brain)
local Arenas = require(Shared.content.Arenas)
local Guard = require(Server.common.Guard)
local Session = require(Server.fight.Session)
local Bodies = require(Server.fight.Bodies)
local World = require(Server.fight.World)
local Takes = require(ReplicatedStorage.Reel.takes)
local Hands = require(ReplicatedStorage.Reel.hands)
-- Set in the command bar before Play: Only = "duel,ult-Firebird" films just the takes whose name begins so.
local ONLY = workspace:GetAttribute("Only") or ""
local SETTLE = 4 -- seconds for the arena to load and its light to arrive, before the pink picture

local line = Instance.new("RemoteEvent")
line.Name = "ReelLine"
line.Parent = ReplicatedStorage
local session, hero, ready, count = nil, nil, false, 0
Guard.on("Press", function(p, kind, value) if session then session:press(p, kind, value) end end)
Guard.on("Steer", function(p, a, b, c, d) if session then session:steer(p, a, b, c, d) end end)
line.OnServerEvent:Connect(function(_, what) if what == "ready" then ready = true end end)

-- Hair made by Roblox, free in its shop, so nobody in the film is bald. One that does not load is left out.
local HAIR = { Fire = 376524487, Water = 280659144, Earth = 376548738, Air = 63690008 }
local function hair(model, lead)
	local good, err = pcall(function()
		local d = Instance.new("HumanoidDescription")
		d.HairAccessory = tostring(HAIR[lead])
		local from = Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
		local a = from:FindFirstChildOfClass("Accessory")
		if a then
			a.Parent = nil
			model:FindFirstChildOfClass("Humanoid"):AddAccessory(a)
		end
		from:Destroy()
	end)
	if not good then print("REEL no hair for", lead, err) end
end

-- The player's body wears what the game's own trained fighters wear (Bodies.bot).
local function dressed(p, lead, rng)
	local model = Bodies.bot(lead, "Look", rng)
	local look = Instance.new("HumanoidDescription")
	look.HeadColor, look.LeftArmColor, look.RightArmColor = model.Head.Color, model.LeftHand.Color, model.RightHand.Color
	look.TorsoColor, look.LeftLegColor, look.RightLegColor = model.UpperTorso.Color, model.LeftUpperLeg.Color, model.RightUpperLeg.Color
	p:LoadCharacterWithHumanoidDescriptionAsync(look)
	local c = p.Character
	c:WaitForChild("Humanoid", 10).BreakJointsOnDeath = false
	c.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	c:WaitForChild("HumanoidRootPart", 10)
	for _, d in model:GetChildren() do
		local w = d:IsA("BasePart") and d:FindFirstChildOfClass("WeldConstraint")
		local on, mine = w and w.Part0, nil
		if on and on.Parent == model then mine = c:FindFirstChild(on.Name) end
		if not mine then continue end
		local piece = d:Clone()
		for _, old in piece:GetChildren() do old:Destroy() end
		piece.CFrame = mine.CFrame * on.CFrame:ToObjectSpace(d.CFrame)
		local new = Instance.new("WeldConstraint")
		new.Part0, new.Part1, new.Parent = mine, piece, piece
		piece.Parent = c
	end
	model:Destroy()
	return c
end

local worlds = {}
local function film(take)
	local p = Players:GetPlayers()[1]
	local rng = Random.new(take.seed or 1)
	local function roll() return rng:NextNumber() end
	local arena = nil
	for _, a in Arenas do if a.id == take.arena then arena = a end end
	if not worlds[arena.grid] then local _, o = World.build(1, arena.grid); worlds[arena.grid] = o end
	local models, left = {}, #take.fighters
	for i, x in take.fighters do
		task.spawn(function()
			local good, m = pcall(function() return if i == 1 then dressed(p, x.lead, rng) else Bodies.bot(x.lead, x.lead, rng) end)
			if good then models[i] = m; hair(m, x.lead) else warn("REEL no body:", m) end
			left -= 1
		end)
	end
	while left > 0 do task.wait() end
	ready, count = false, 0
	local over = false
	local now = Session.new(worlds[arena.grid], function() over = true end, {
		countdown = 0, grid = arena.grid, ground = arena.ground, wind = arena.wind, ring = take.ring, open = not take.ko,
		info = { mode = if take.ring then "brawl" else "duel", arena = arena.id, round = take.round, reel = take.id, view = take.view, length = take.seconds },
	})
	local hands = {}
	for i, x in take.fighters do
		local h = Hands.new(x.plan, Brain.new(8, roll, "rusher"))
		for _, s in x.plan do if s[1] == "brain" then h.brain = Brain.new(s[2], roll, "rusher") end end
		hands[i] = h
		local brain = { foe = if i == 1 then 2 else 1 }
		function brain.input(self, fight, me, _, dt)
			if not now.live then return { moveX = 0, moveZ = 0, faceX = me.fx, faceZ = me.fz } end
			local foe = fight.fighters[now:foe(me.id) or self.foe]
			local q = h:input(fight, me, foe, dt)
			self.foe = h.brain.foe and h.plan[h.n] and h.plan[h.n][1] == "brain" and h.brain.foe or foe.id
			return q
		end
		now:add({ player = if i == 1 then p else nil, brain = if i == 1 then nil else brain, model = models[i], name = x.lead }, i, { sets = x.sets })
		if i == 1 then hero = brain end
		local f = now.fight.fighters[i]
		f.hp *= x.hp or 1
		f.ult = x.ult or 0
	end
	now:start()
	for i, x in take.fighters do now:put(i, Vector3.new(x.at[1], 4, x.at[2])) end
	session = now
	-- Nobody moves until the picture stands.
	local from = os.clock()
	while not ready and os.clock() - from < 25 do task.wait() end
	task.wait(SETTLE)
	-- Step = true: each take waits until Go names it, so every take gets a recording of its own.
	if workspace:GetAttribute("Step") then
		print("REEL READY " .. take.id)
		while workspace:GetAttribute("Go") ~= take.id do task.wait() end
	end
	line:FireClient(p, "roll", take.id, take.seconds)
	task.wait(0.5)
	now.live = true
	from = os.clock()
	local gone, ended = {}, nil
	while os.clock() - from < take.seconds do
		task.wait(0.1)
		if over then ended = ended or os.clock(); if os.clock() - ended > 4 then break end end
		if take.ring then
			for i, f in now.fight.fighters do
				if f.state ~= "dead" then gone[i] = nil; continue end
				gone[i] = gone[i] or os.clock()
				if os.clock() - gone[i] > 2.8 then
					local a = roll() * 6.28
					now:respawn(i, Vector3.new(math.cos(a) * 26, 4, math.sin(a) * 26), 1)
				end
			end
		end
	end
	line:FireClient(p, "cut", take.id)
	print("REEL DONE " .. take.id)
	task.wait(1)
	session, now.over, hero = nil, true, nil
	now:clean()
	for i, m in models do if i > 1 then m:Destroy() end end
	task.wait(0.5)
end

local sent = 0
RunService.Heartbeat:Connect(function(dt)
	if not session then return end
	local good, err = pcall(session.step, session, dt)
	if not good then warn("REEL server error:", err) end
	-- The player's own hands: decided here, pressed on their screen through the game's own buttons.
	if hero and session.live and not session.over then
		local f, e = session.fight.fighters[1], session.entries[1]
		local q = hero:input(session.fight, f, nil, dt)
		sent += dt
		local acts = {}
		for _, k in { "swap", "dash", "ult", "skill", "strike" } do if q[k] then acts[k] = q[k] end end
		if (q.guard == true) ~= (hero.guarding == true) then hero.guarding = q.guard == true; acts.guard = hero.guarding end
		if next(acts) or sent > 1 / 30 then sent = 0; line:FireClient(e.player, "hands", q.moveX, q.moveZ, acts) end
	elseif hero and hero.said ~= session then
		hero.said = session
		line:FireClient(session.entries[1].player, "hands", 0, 0, {})
	end
end)

while #Players:GetPlayers() == 0 do task.wait(0.2) end
task.wait(3)
local done = 0
for _, take in Takes do
	local wanted = ONLY == ""
	for _, name in string.split(ONLY, ",") do if name ~= "" and string.sub(take.id, 1, #name) == name then wanted = true end end
	if not wanted then continue end
	local good, err = pcall(film, take)
	if not good then warn("REEL take failed:", take.id, err); session = nil; task.wait(2) end
	done += 1
end
print("REEL ALL DONE", done)
workspace:SetAttribute("ReelDone", true)
