--!strict
-- Builds the lobby on this player's own device and puts the player in it: the Choice Room for someone
-- new, the plaza for everyone else. Built a few milliseconds at a time behind a title screen.
--   World.show("room" | "lobby", where?)   returns when it stands and the player is in it
--   World.place(cf)                        moves the player
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Text = require(Shared.api.Text)
local Layout = require(Shared.lobby.Layout)
local Client = script.Parent.Parent
local Quality = require(Client.fx.Quality)
local Sfx = require(Client.fx.Sfx)
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Panel = require(script.Parent.Panel)
local world = script.Parent.world
local Kit = require(world.Kit)

local World = {}
local SLICE = 0.007 -- seconds of building per frame
local player = Players.LocalPlayer
local C = Color3.fromRGB
World.kit = nil :: Kit.Kit?
World.showing = nil :: string?
World.spawn = CFrame.new(0, 6, 26)

---------------------------------------------------------------- Title screen
local veil: any = nil
function World.veil(text: string)
	if not veil then
		local g = Ui.make("ScreenGui", player:WaitForChild("PlayerGui"), { Name = "Veil", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 50 })
		local back = Ui.make("CanvasGroup", g, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) })
		Ui.make("UIGradient", back, { Rotation = 90, Color = ColorSequence.new(C(52, 34, 64), C(232, 132, 92)) })
		local mid = Ui.make("Frame", back, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(900, 320) })
		Panel.scale(mid, 1000, 520)
		for i, e in { "Fire", "Water", "Earth", "Air" } do
			local gem = Ui.make("Frame", mid, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (i - 2.5) * 74, 0, 34), Size = UDim2.fromOffset(40, 40), Rotation = 45, BackgroundColor3 = Ui.TINT[e] })
			Ui.round(gem, 9)
			TweenService:Create(gem, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, i * 0.2), { Position = UDim2.new(0.5, (i - 2.5) * 74, 0, 20) }):Play()
		end
		Ui.text(mid, Text.get("lobby.title"), 84, { Font = Enum.Font.GothamBlack, Position = UDim2.fromOffset(0, 84), TextWrapped = false })
		local line = Ui.text(mid, text, 26, { Font = Panel.BODY, Position = UDim2.fromOffset(0, 200) })
		local track = Ui.make("Frame", mid, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 256), Size = UDim2.fromOffset(420, 10), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.5 })
		Ui.round(track, 5)
		local fill = Ui.make("Frame", track, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.PAPER })
		Ui.round(fill, 5)
		veil = { gui = g, back = back, line = line, fill = fill }
	end
	veil.line.Text = text
end
local function progress(k: number) if veil then veil.fill.Size = UDim2.fromScale(k, 1) end end
function World.lift()
	local v = veil
	if not v then return end
	veil = nil
	TweenService:Create(v.back, TweenInfo.new(0.6), { GroupTransparency = 1 }):Play()
	task.delay(0.65, function() v.gui:Destroy() end)
end

---------------------------------------------------------------- Light
local function one(class: string): any
	return Lighting:FindFirstChildOfClass(class) or Ui.make(class, Lighting, {})
end
local function light()
	Lighting.ClockTime, Lighting.GeographicLatitude = 16.4, 28
	Lighting.Brightness, Lighting.ExposureCompensation = 2.3, 0
	Lighting.Ambient, Lighting.OutdoorAmbient = C(96, 88, 112), C(128, 120, 142)
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.75, 0.6
	Lighting.GlobalShadows, Lighting.ShadowSoftness = Quality.at(2), 0.35
	local air = one("Atmosphere")
	air.Density, air.Offset, air.Color, air.Decay, air.Glare, air.Haze = 0.3, 0.15, C(206, 212, 232), C(236, 160, 120), 0.25, 1.4
	local bloom = one("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.3, 24, 1.8
	local grade = one("ColorCorrectionEffect")
	grade.Brightness, grade.Contrast, grade.Saturation, grade.TintColor = 0, 0.08, 0.12, C(255, 249, 240)
	if Quality.at(2.5) then
		local rays = one("SunRaysEffect")
		rays.Intensity, rays.Spread = 0.05, 0.6
	end
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Ui.make("Clouds", workspace.Terrain, {})
	clouds.Cover, clouds.Density, clouds.Color = 0.56, 0.5, C(255, 240, 232)
end

---------------------------------------------------------------- The player's body
local function hold(on: boolean)
	local body = player.Character
	local root = body and body:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then root.Anchored = on end
end
function World.place(cf: CFrame)
	local body = player.Character
	if not body or not body:FindFirstChild("HumanoidRootPart") then return end
	body:PivotTo(cf)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	cam.CFrame = CFrame.lookAt((cf * CFrame.new(0, 6, 14)).Position, cf.Position + Vector3.new(0, 1.5, 0))
end
local function arrive(body: Model)
	body:WaitForChild("HumanoidRootPart")
	body:WaitForChild("Humanoid")
	task.wait() -- after Roblox has put the body at its own spawn point
	if World.showing then World.place(World.spawn) else hold(true) end
end
player.CharacterAdded:Connect(arrive)
if player.Character then task.spawn(arrive, player.Character) end

---------------------------------------------------------------- Building
-- Whether a temple's Guardian is awake for this player. Their own wakes at the end of the story.
function World.awake(d: any, e: string): boolean
	if not d then return false end
	if e == d.start then return d.story.done.Finale2 ~= nil end
	return table.find(d.story.temples, e) ~= nil
end

function World.show(what: string, where: CFrame?)
	if where then World.spawn = where end
	if World.showing == what then World.place(World.spawn); return end
	World.veil(Text.get(if what == "room" then "lobby.loadRoom" else "lobby.loadLobby"))
	World.showing = nil
	hold(true)
	progress(0)
	light()
	local detail = math.clamp(math.floor(Quality.level), 1, 3)
	local k = Kit.new("Lobby", detail)
	local since, steps, guess = os.clock(), 0, if what == "room" then 10 else 60
	k.breathe = function()
		steps += 1
		progress(math.min(0.95, steps / guess))
		if os.clock() - since > SLICE then task.wait(); since = os.clock() end
	end
	local breathe = k.breathe :: () -> ()
	k.folder.Parent = workspace
	if what == "room" then
		require(world.Room).build(k)
	else
		local Plaza, Temples, Land = require(world.Plaza), require(world.Temples), require(world.Land)
		Plaza.build(k)
		for e in Layout.Temples do Temples.build(k, e, World.awake(Save.data(), e)) end
		Land.paint(workspace.Terrain, breathe)
		local x, z = Layout.at(Layout.Temples.Water.way, 0, Layout.ROOST.out)
		Sfx.ambience(Vector3.new(x, 10, z))
	end
	Kit.run(k)
	-- The plain floor the server keeps under everybody is not needed here any more.
	local floor = workspace:FindFirstChild("Floor")
	if floor and what == "lobby" then floor:Destroy() end
	local old = World.kit
	World.kit, World.showing = k, what
	hold(false)
	World.place(World.spawn)
	if old then old.folder:Destroy() end
	progress(1)
	Sfx.music("menu")
	World.lift()
end

-- Slow devices: fx/Quality lowers its level by itself; the scenery follows.
task.spawn(function()
	while true do
		task.wait(4)
		local k = World.kit
		local want = math.clamp(math.floor(Quality.level), 1, 3)
		if k and want < k.detail then
			Kit.lower(k, want)
			Lighting.GlobalShadows = Quality.at(2)
		end
	end
end)
-- Fallen off the edge of the world.
task.spawn(function()
	while true do
		task.wait(0.25)
		local body = player.Character
		local root = body and body:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and World.showing == "lobby" and root.Position.Y < -30 or root and World.showing == "room" and root.Position.Y < Layout.ROOM.y - 12 then World.place(World.spawn) end
	end
end)
return World
