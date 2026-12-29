--!strict
-- What the lobby's show stage puts on its pedestals: a copy of the player's own body with one item of the shop,
-- in a calm loop. The items are Rules.featured() (shared/content/Market).
--   local stop = Showcase.put(item, cframe, parent)     cframe = the floor under the body; it looks where cframe looks
-- A trail needs a flat top 8 studs across, because its body jogs in a circle. Without a body yet, it waits for one.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Client = script.Parent.Parent
local Rules = require(game:GetService("ReplicatedStorage").Shared.content.Market)
local Aura = require(Client.fx.Aura)
local Grand = require(Client.fx.Grand)
local Palette = require(Client.fx.Palette)
local Copy = require(script.Parent.Copy)
local Dances = require(script.Parent.Dances)
local Play = require(script.Parent.Play)
local Picture = require(script.Parent.Picture)
local Tags = require(script.Parent.Tags)
local Themes = require(script.Parent.Themes)
local Trails = require(script.Parent.Trails)
local Showcase = {}
local FAR, ROUND, PACE = 140, 2.9, 2.6 -- studs from the camera; radius and speed of the jogging circle
type Act = { step: ((number) -> ())?, stop: () -> () }

local function dance(m: Model, id: string, element: string): Act
	Play.start(m, id, element)
	-- An emote ends; a pause, then again.
	local rest = 0
	return {
		step = function(dt)
			if Play.now(m) then rest = 1.4 else rest -= dt; if rest <= 0 then Play.start(m, id, element) end end
		end,
		stop = function() Play.stop(m) end,
	}
end
local function trail(m: Model, cf: CFrame, id: string): Act
	Copy.track(m, "run", "rbxassetid://913376220")
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart
	local high, a = cf:PointToObjectSpace(root.Position).Y, 0
	local t = Trails.put(m, id)
	return {
		step = function(dt)
			a += dt * PACE
			root.CFrame = cf * CFrame.new(math.sin(a) * ROUND, high, math.cos(a) * ROUND) * CFrame.Angles(0, a - math.pi / 2, 0)
			if t then t.step(true, dt) end
		end,
		stop = function() if t then t.stop() end end,
	}
end
local function begin(i: Rules.Item, m: Model, cf: CFrame): Act
	if i.id == "vip" then
		local pose = dance(m, "ArmsCrossed", "Fire")
		local koi = Trails.put(m, "GoldKoi")
		local off = Tags.put(m, Players.LocalPlayer.DisplayName, nil, true)
		return { step = function(dt) (pose.step :: any)(dt); if koi then koi.step(true, dt) end end, stop = function() pose.stop(); if koi then koi.stop() end; off() end }
	end
	local l = i.look :: any
	local kind, element = string.match(l.place, "^(%w+):?(%w*)$")
	if kind == "theme" then
		Palette.wear(m, element :: string, Themes.All[l.id])
		Aura.attach(m, element :: string)
		Aura.power(m, 0.8)
		local pose = dance(m, "ElementJuggle", element :: string)
		return { step = pose.step, stop = function() pose.stop(); Aura.detach(m) end }
	elseif kind == "trail" then return trail(m, cf, l.id)
	elseif kind == "finisher" then
		-- The finisher itself would shake every screen near it: a victory pose in its colours stands for it.
		local pose = dance(m, "VictoryLeap", "Fire")
		local face = Picture.FACE[l.id]
		local tint = if face and face[2] then face[2] else { Color3.new(1, 1, 1), Color3.new(1, 1, 1) }
		local at = Grand.holder(cf * CFrame.new(0, 0.4, 0) * CFrame.Angles(math.pi / 2, 0, 0))
		at.Parent = m
		Grand.emitter(at, { tex = "star", color = tint, size = { 0, 1.1, 0 }, clear = { 0, 0.1, 1 }, life = { 1, 1.8 }, rate = 12, speed = { 3, 6 }, spread = 32, turn = 90, glow = 0.8 })
		return { step = pose.step, stop = pose.stop }
	end
	return dance(m, l.id, "Fire")
end
function Showcase.put(i: Rules.Item, cf: CFrame, parent: Instance): () -> ()
	local m: Model?, act: Act?, from: Model? = nil, nil, nil
	local function clear()
		if act then act.stop(); act = nil end
		if m then m:Destroy(); m = nil end
	end
	local con = RunService.Heartbeat:Connect(function(dt)
		local own = Players.LocalPlayer.Character
		if (workspace.CurrentCamera.CFrame.Position - cf.Position).Magnitude > FAR then clear(); return end
		-- Dressed like the player now is, also after a new body.
		if own ~= from then clear() end
		if not m then
			if not own or not own:FindFirstChild("Head") or not own:FindFirstChildOfClass("Humanoid") then return end
			from = own
			m = Copy.of(cf, parent)
			if m then act = begin(i, m, cf) end
		end
		if act and act.step then act.step(math.min(dt, 0.1)) end
	end)
	return function() con:Disconnect(); clear() end
end
Showcase.can = function(i: Rules.Item): boolean return i.id == "vip" or i.look ~= nil and (Themes.All[i.id] or Trails.All[i.id] or Dances[i.id] or Picture.FACE[i.id]) ~= nil end
return Showcase
