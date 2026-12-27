--!nocheck
-- Studio only: the screen that is recorded. Presses the fighter's buttons, takes everything written off the
-- picture, frames it upright and prints what happened when, so sound can be laid under it afterwards.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local Shared = ReplicatedStorage.Shared
-- In Studio the folder may load after this script; check.luau keeps it elsewhere.
local Client = if script.Parent.Parent == player then script.Parent:WaitForChild("Client") else script.Parent.Parent.Parent.client
local Arenas = require(Shared.content.Arenas)
local Moves = require(Shared.rules.Moves)
local Net = require(Shared.api.Net)
local Hud = require(Client.common.Hud)
local FightClient = require(Client.common.FightClient)
local Cine = require(Client.fx.Cine)
local Quality = require(Client.fx.Quality)
local Sfx = require(Client.fx.Sfx)
local Life = require(Client.match.stages.Life)
local Sceneries = require(Client.match.Sceneries)
local line = ReplicatedStorage:WaitForChild("ReelLine")
local UP, FLAT = Vector3.yAxis, Vector3.new(1, 0, 1)

local press
local connect = Hud.connect
Hud.connect = function(fn) press = fn; connect(fn) end
FightClient.ground = function(info)
	for _, a in Arenas do if a.id == info.arena then return a.grid, a.ground, Sceneries[a.id] end end
	return nil
end
Sfx.music = function() end -- its licence ends at Roblox's door
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)

-- One pink picture marks the start of a take in the recording.
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.IgnoreGuiInset = "ReelMark", false, 1000, true
local pink = Instance.new("Frame")
pink.Size, pink.BackgroundColor3, pink.BorderSizePixel, pink.Visible = UDim2.fromScale(1, 1), Color3.fromRGB(255, 0, 255), 0, false
pink.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local info, take, from, notes = nil, nil, 0, {}
local function note(...)
	if not take then return end
	local t = { string.format("%.3f", os.clock() - from) }
	for _, v in { ... } do table.insert(t, tostring(v)) end
	table.insert(notes, table.concat(t, "|"))
end
local yieldTill, cutAt = 0, 0 -- until when the game's own camera has the picture
Net.Match.OnClientEvent:Connect(function(kind, x)
	if kind ~= "start" then return end
	info = x
	task.delay(1, function() line:FireServer("ready") end)
end)
Net.Events.OnClientEvent:Connect(function(list)
	for _, e in list do
		if e.type == "impulse" or e.type == "reaction" then continue end
		note(e.type, e.id or 0, e.from or 0, e.move or "", e.element or "", if e.type == "move" then e.startup elseif e.type == "cine" then e.time else "", if e.heavy then "heavy" else "")
		local def = e.type == "move" and Moves.ById[e.move]
		if def and def.ultimate and (e.id == 1 or info and info.mode == "duel") then yieldTill = os.clock() + e.startup + 0.35
		elseif e.type == "ko" and e.last then yieldTill = os.clock() + 2.2 end
	end
end)
local go = Vector3.zero
line.OnClientEvent:Connect(function(what, a, b, acts)
	if what == "hands" then
		go = Vector3.new(a, 0, b)
		if press then for k, v in acts do press(k, v) end end
	elseif what == "roll" then
		pink.Visible = true
		task.wait(0.15)
		pink.Visible = false
		notes = {}
		take, from, cutAt = a, os.clock(), os.clock()
		note("begin", b)
	elseif what == "cut" then
		note("cut")
		print("REEL|" .. a .. "|" .. table.concat(notes, "\nREEL|" .. a .. "|"))
		take = nil
	end
end)
RunService:BindToRenderStep("ReelWalk", Enum.RenderPriority.Input.Value + 1, function()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum:Move(go) end
end)

-- Everything written goes. The bars of an ultimate too: an upright picture has no room for them.
RunService:BindToRenderStep("ReelClean", Enum.RenderPriority.Last.Value + 1, function()
	Quality.level = 3
	for _, g in player.PlayerGui:GetChildren() do
		if g.Name == "ReelMark" or not g:IsA("ScreenGui") then continue end
		if g.Name == "CineBars" then
			for _, f in g:GetChildren() do if f.Name == "0" or f.Name == "1" then f.Visible = false end end
		else g.Enabled = false end
	end
	for _, f in info and info.fighters or {} do
		local root = f.model and f.model:FindFirstChild("HumanoidRootPart")
		local m = root and root:FindFirstChild("Mark")
		if m then m.Enabled = false end
	end
end)

---------------------------------------------------------------- The picture
local function rootOf(id)
	local f = info and (info.fighters[id] or info.fighters[tostring(id)])
	return f and f.model and f.model:FindFirstChild("HumanoidRootPart")
end
local WIDE = 1.42 -- how much taller an upright picture sees than the game's own
local own, side = false, 1
local rival, taken = 2, 0 -- in the brawl: the nearest opponent, kept for a while
local eye, aim = nil, nil
local function smooth(was, to, dt, rate) return if was then was:Lerp(to, 1 - math.exp(-dt * rate)) else to end
RunService:BindToRenderStep("ReelView", Enum.RenderPriority.Camera.Value + 3, function(dt)
	own = false
	local a, b = rootOf(1), rootOf(2)
	if info and a and info.mode == "brawl" then
		if os.clock() - taken > 1.4 or not rootOf(rival) then
			local near = 1e9
			for id in info.fighters do
				id = tonumber(id)
				local o = id ~= 1 and rootOf(id)
				local d = if o then (o.Position - a.Position).Magnitude else 1e9
				if d < near then near, rival, taken = d, id, os.clock() end
			end
		end
		b = rootOf(rival)
	end
	if not info or not a or not b then eye = nil; return end
	local view = info.view
	if Cine.active() or os.clock() < yieldTill then eye, aim = nil, nil; return end
	local cam = workspace.CurrentCamera
	local floor = info.origin.Y
	local p, q = a.Position, b.Position
	local way = (q - p) * FLAT
	local gap = way.Magnitude
	local dir = if gap > 0.5 then way.Unit else a.CFrame.LookVector
	local right = dir:Cross(UP)
	local mid = (p + q) / 2
	local t = os.clock() - cutAt
	local to, look, rate
	if view == "low" then -- near the floor behind the shoulder: the opponent stands large above it
		to = p - dir * (6.4 + gap * 0.12) + right * 5 - UP * 0.6
		look = p:Lerp(q, 0.62) + UP * 1.6
		rate = 7
	elseif view == "back" then -- higher, both and the place around them
		local g = math.min(gap, 22)
		to = p - dir * (8 + g * 0.35) + right * 4.2 + UP * (2.6 + g * 0.14)
		look = p:Lerp(q, math.min(0.55, 12 / math.max(gap, 1))) + UP * 1
		rate = 6
	elseif view == "side" then
		-- The side with more arena behind it, kept for the whole take so left stays left.
		if not eye then side = if (mid + right * 20 - info.origin).Magnitude < (mid - right * 20 - info.origin).Magnitude then 1 else -1 end
		local was = eye and ((eye - mid) * FLAT)
		local out = right * side
		if was and was:Dot(out) < 0 then out = -out; side = -side end -- they have passed each other
		local far = math.clamp((gap + 7) * 1.08, 11, 36)
		to = mid + out * far - dir * far * 0.28 + UP * (0.2 + far * 0.06)
		look = mid + UP * 1.2
		rate = 5
	elseif view == "crane" then
		local w = t * 0.12
		to = info.origin + Vector3.new(math.cos(w) * 46, 17 + math.sin(t * 0.3) * 5, math.sin(w) * 46)
		look = info.origin:Lerp(p, 0.35) + UP * 2
		rate = 3
	else -- orbit
		local w = math.rad(-80 + t * 8)
		to = mid + (right * math.cos(w) + dir * math.sin(w)) * (gap * 0.6 + 9) + UP * (-0.8 + t * 0.35)
		look = mid + UP * (2.6 + t * 0.12)
		rate = 9
	end
	to = Vector3.new(to.X, math.max(to.Y, floor + 1), to.Z)
	eye, aim = smooth(eye, to, dt, rate), smooth(aim, look, dt, rate * 1.4)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(eye, aim)
	own = true
end)
-- After the game has set its own (Fx, Camera + 5).
RunService:BindToRenderStep("ReelLens", Enum.RenderPriority.Camera.Value + 6, function()
	-- The lens angle counts from top to bottom, so the middle of a wide picture is the same as an upright one.
	local cam = workspace.CurrentCamera
	cam.FieldOfView = math.clamp(math.deg(2 * math.atan(math.tan(math.rad(cam.FieldOfView) / 2) * (if own then 1.12 else WIDE))), 30, 100)
end)

Life.all = true -- the whole arena keeps moving, also behind the camera
Life.start()
FightClient.start(function() end)
