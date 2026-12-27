--!nocheck
-- Studio only: one player's machine. Presses what the server's brain decides through the game's own
-- buttons, and lets the judge of tests/hits watch this screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local Shared = ReplicatedStorage.Shared
local Client = player:WaitForChild("PlayerScripts"):WaitForChild("Client")
local Arenas = require(Shared.content.Arenas)
local Net = require(Shared.api.Net)
local Hud = require(Client.common.Hud)
local FightClient = require(Client.common.FightClient)
local Sceneries = require(Client.match.Sceneries)
local Judge = require(ReplicatedStorage:WaitForChild("Judge").judge)
local Acts = require(Client.fx.Acts)
local parts = { Anim = require(Client.fx.Anim), Show = require(Client.fx.Show), Director = require(Client.fx.Director), Camera = require(Client.fx.Camera) }
local remote = ReplicatedStorage:WaitForChild("Hits")

local press
local connect = Hud.connect
Hud.connect = function(fn) press = fn; connect(fn) end

FightClient.ground = function(info)
	for _, a in Arenas do if a.id == info.arena then return a.grid, a.ground, Sceneries[a.id] end end
	return nil
end

-- The time of the fight stands on the screen, so a fault in the list is easy to find in the video.
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.IgnoreGuiInset = "HitsClock", false, 100, true
gui.Parent = player:WaitForChild("PlayerGui")
local clock = Instance.new("TextLabel")
clock.Size, clock.Position = UDim2.fromOffset(220, 26), UDim2.new(0.5, -110, 1, -28)
clock.BackgroundColor3, clock.BackgroundTransparency = Color3.new(), 0.4
clock.TextColor3, clock.TextSize, clock.Font = Color3.new(1, 1, 1), 18, Enum.Font.Code
clock.Parent = gui

-- The judge changes the drawing modules to listen in; each round starts from the originals.
local plain = {}
for name, m in parts do plain[name] = table.clone(m) end
local s, judge, round, from = nil, nil, 0, 0
Net.Match.OnClientEvent:Connect(function(kind, info)
	if kind ~= "start" then return end
	round, from = info.round or round + 1, os.clock()
	for name, m in parts do for k, v in plain[name] do if type(v) == "function" then m[k] = v end end end
	local now = { t = 0, seats = {}, watch = {}, server = { server = { load = function() return require(Shared.rules.Moves) end } }, problems = function() return {} end }
	for id, f in info.fighters do now.seats[tonumber(id)] = { id = tonumber(id), team = f.team } end
	local me = now.seats[info.you]
	me.world, me.client = { t = 0, workspace = workspace }, FightClient
	for name, m in parts do me[name] = m end
	me.Acts = Acts -- the judge learns the new moves' poses from it
	me.models = {}
	for id, f in info.fighters do me.models[tonumber(id)] = f.model end
	judge, s = Judge.new(now), now
end)
Net.Events.OnClientEvent:Connect(function(list)
	if not s then return end
	for _, seat in s.seats do if seat.world then s.watch.fired(seat, list) end end
end)
-- Just after a picture was drawn, when everything still stands as it was seen: a leaping body is held back
-- by its root attachment only for the picture itself (Anim, PreRender).
RunService.PreAnimation:Connect(function()
	if not s then return end
	s.t = os.clock() - from
	clock.Text = string.format("round %d  %6.2f s", round, s.t)
	for _, seat in s.seats do
		if not seat.world then continue end
		seat.world.t = s.t
		local good, err = pcall(s.watch.drawn, seat)
		if not good then warn("HITS picture:", err); s = nil end
	end
end)

local go = Vector3.zero
remote.OnClientEvent:Connect(function(kind, x)
	if kind == "hands" then
		go = Vector3.new(x.x, 0, x.z)
		if go.Magnitude > 1 then go = go.Unit end
		if not press then return end
		for k, v in x.acts do
			if k ~= "jump" then press(k, v); continue end
			local info = FightClient.info()
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum and info and (info.state == "idle" or info.state == nil) then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
		end
	elseif kind == "judge" and judge then
		local done = judge
		s, judge, go = nil, nil, Vector3.zero
		local good, out = pcall(done.verdict)
		if not good then remote:FireServer(x, { "judge failed: " .. tostring(out) }); return end
		local groups, order = {}, {}
		for _, f in out.faults do
			local k = f.code .. " | " .. f.key
			if not groups[k] then groups[k] = { n = 0 }; table.insert(order, k) end
			groups[k].n += 1
			if groups[k].n <= 3 then groups[k][groups[k].n] = string.format("%.2f s: %s", f.t, f.detail) end
		end
		table.sort(order, function(a, b) return groups[a].n > groups[b].n end)
		local lines = {}
		for _, k in order do table.insert(lines, string.format("%3d | %s | %s", groups[k].n, k, table.concat(groups[k], " ; "))) end
		remote:FireServer(x, lines)
	end
end)
RunService:BindToRenderStep("HitsWalk", Enum.RenderPriority.Input.Value + 1, function()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and s then hum:Move(go) end
end)

FightClient.start(function() end)
