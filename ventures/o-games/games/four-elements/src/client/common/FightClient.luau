--!strict
-- One player's side of a fight, the same in every place: reads the controls, shows your own moves
-- before the server answers (Guess), passes events on to fx/Show and keeps the camera on the target.
-- Owner: match (stream 4). Usage:
--   FightClient.start(ended)   once per place; `ended(info)` runs after a fight's last seconds
--   FightClient.info()         the current fight or nil
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Bus = require(Shared.api.Bus)
local Net = require(Shared.api.Net)
local Push = require(Shared.body.Push)
local Fight = require(Shared.rules.Fight)
local Guess = require(Shared.rules.Guess)
local Map = require(Shared.rules.Map)
local fx = script.Parent.Parent.fx
local Camera = require(fx.Camera)
local Ground = require(fx.Ground)
local Sfx = require(fx.Sfx)
local Show = require(fx.Show)
local Coach = require(script.Parent.Coach)
local Hud = require(script.Parent.Hud)
local Ui = require(script.Parent.Ui)

local FightClient = {}
local player = Players.LocalPlayer
local match: any = nil
local guess: Guess.Guess? = nil
local guarding = 0 -- when the guard button went down; 0 while it is up
local target: number? = nil -- the opponent the camera and body face

local function rootOf(id: number): BasePart?
	local f = match and match.fighters[id]
	return if f and f.model and f.model.Parent then f.model:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end
function FightClient.info(): any return match end

-- The nearest opponent still standing. The current one is kept unless another is clearly closer.
local function aim(): number?
	local me = rootOf(match.you)
	if not me then return target end
	local best, near = nil, math.huge
	for id, f in match.fighters do
		if f.team ~= match.fighters[match.you].team then
			local root = rootOf(id)
			if root then
				local d = (root.Position - me.Position).Magnitude - (if id == target then 6 else 0) + (if match.states[id] == "dead" then 1e4 else 0)
				if d < near then best, near = id, d end
			end
		end
	end
	if best and best ~= target then
		target = best
		Push.aim(match.fighters[match.you].model, match.fighters[best].model)
	end
	return target
end

local function press(kind: string, value: any)
	if not match or match.over then return end
	if kind == "jump" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.FloorMaterial ~= Enum.Material.Air and (match.state == "idle" or match.state == nil) then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
		return
	end
	Net.Press:FireServer(kind, value)
	if kind == "guard" then guarding = if value then os.clock() else 0 end
	if guess then guess:press(kind, value, os.clock()) end
end
-- Keyboard, mouse and gamepad. 1 to 4 pick an element directly.
local KEY: { [Enum.KeyCode]: { any } } = {
	[Enum.KeyCode.Q] = { "dash", true }, [Enum.KeyCode.G] = { "ult", true }, [Enum.KeyCode.E] = { "skill", 1 }, [Enum.KeyCode.R] = { "skill", 2 }, [Enum.KeyCode.C] = { "skill", 3 },
	[Enum.KeyCode.ButtonX] = { "strike", true }, [Enum.KeyCode.ButtonB] = { "dash", true }, [Enum.KeyCode.ButtonY] = { "skill", 1 }, [Enum.KeyCode.ButtonR1] = { "skill", 2 }, [Enum.KeyCode.ButtonR2] = { "skill", 3 }, [Enum.KeyCode.ButtonR3] = { "ult", true },
}
local DIGIT = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4, [Enum.KeyCode.DPadUp] = 1, [Enum.KeyCode.DPadRight] = 2, [Enum.KeyCode.DPadDown] = 3, [Enum.KeyCode.DPadLeft] = 4 }
UserInputService.InputBegan:Connect(function(i, handled)
	if handled or not match then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 then press("strike", true); return end
	if i.KeyCode == Enum.KeyCode.F or i.KeyCode == Enum.KeyCode.ButtonL2 then press("guard", true); return end
	if i.KeyCode == Enum.KeyCode.X or i.KeyCode == Enum.KeyCode.ButtonSelect then Coach.skip(); return end
	local k = KEY[i.KeyCode]
	if k then press(k[1], k[2]); return end
	local n = DIGIT[i.KeyCode]
	local e = n and match.fighters[match.you].elements[n]
	if e then press("swap", e) end
end)
UserInputService.InputEnded:Connect(function(i)
	if match and (i.KeyCode == Enum.KeyCode.F or i.KeyCode == Enum.KeyCode.ButtonL2) then press("guard", false) end
end)

-- Roblox's own chat, player list and health bar would sit on top of the fight HUD.
local function coreGui(on: boolean)
	for _, kind in { Enum.CoreGuiType.Chat, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.EmotesMenu } do
		pcall(function() StarterGui:SetCoreGuiEnabled(kind, on) end)
	end
end
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end)
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)

-- Your own body obeys the rules through your own client; everything else about an event is for show.
local function take(e: any)
	if e.type == "impulse" then
		if e.id == match.you then Push.hit(match.fighters[e.id].model, e.x, e.y, e.z) end
	else
		Show.event(e)
	end
end

local function onEvents(batch: { any })
	if not match then return end
	for _, e in batch do
		if not (guess and guess:event(e, os.clock())) then take(e) end
	end
end

local function predict()
	if not match or match.over or not guess then return end
	local model = match.fighters[match.you].model
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	local root = rootOf(match.you)
	if not hum or not root then return end
	local go = if hum.MoveDirection.Magnitude > 0.1 then hum.MoveDirection else root.CFrame.LookVector
	go = (go * Vector3.new(1, 0, 1)).Unit
	local e = guess:step(os.clock(), hum.FloorMaterial ~= Enum.Material.Air, go.X, go.Z)
	if e then
		take(e)
		-- Your own client moves your body, so a dash can also leave at once.
		if e.type == "dash" then Push.hit(model, go.X * Fight.K.DASH_SPEED, 0, go.Z * Fight.K.DASH_SPEED) end
	end
	if guess:refused(os.clock(), player:GetNetworkPing() * 2 + 0.25) then Show.stop(match.you) end
end

local function onSnapshot(s: any)
	if not match or not s[match.you] then return end
	for i, x in s do match.states[i] = x.state end
	local me, foe = s[match.you], s[aim() or 0]
	match.state = me.state
	if guess then
		guess:snapshot(me, os.clock())
		if guess.pending[1] then me.element = guess.element end -- a swap the server has not answered yet
	end
	if foe then Hud.snapshot(me, foe) end
	-- Your own guard rises with the button; the server confirms within a few snapshots.
	Show.snapshot(s, guarding > 0 and me.state == "idle" and me.guard > 5 and os.clock() - guarding < 0.3)
end

local function open(info: any)
	if match then FightClient.stop() end
	match = info
	match.states = {}
	guarding, target = 0, nil
	local you = info.fighters[info.you]
	guess = Guess.new(info.you, you.elements[1], you.loadout, you.ults)
	Bus.fire("fight", "start", info)
	coreGui(false)
	Ground.build(info.origin, Map.baseAt)
	Sfx.music(nil)
	if you.model then Push.attach(you.model, nil) end
	Hud.open(info, aim())
	Show.open(info)
	local touch = player.PlayerGui:FindFirstChild("TouchGui")
	local jump = touch and touch:FindFirstChild("JumpButton", true)
	if jump then (jump :: any).Visible = false end
	task.spawn(function()
		for n = info.countdown, 1, -1 do
			if match ~= info then return end
			Hud.banner(tostring(n), Ui.PAPER, 0.8)
			Sfx.play("count")
			task.wait(1)
		end
		if match ~= info then return end
		Hud.banner("FIGHT!", Ui.GOLD, 0.8)
		Sfx.play("fight")
		Sfx.music("fight")
	end)
end
function FightClient.stop()
	if not match then return end
	local over = match
	match, guess, target = nil, nil, nil
	Show.close()
	Coach.close()
	Hud.close()
	for _, f in over.fighters do if f.model then Push.detach(f.model) end end
	coreGui(true)
end

local sent = 0
local function frame(dt: number)
	if not match then
		if FightClient.backdrop then Camera.idle(Vector3.zero) end
		return
	end
	local me, foe = rootOf(match.you), rootOf(aim() or 0)
	if not me or not foe then return end
	local hum = (me.Parent :: Instance):FindFirstChildOfClass("Humanoid") :: Humanoid
	local dir = Camera.fight(me, foe, match.origin, dt, Hud.clear())
	Ground.see(workspace.CurrentCamera.CFrame.Position, me.Position, foe.Position)
	hum.AutoRotate = false
	if match.state ~= "stun" and match.state ~= "knocked" and match.state ~= "down" and match.state ~= "held" and not match.over then
		me.CFrame = me.CFrame:Lerp(CFrame.lookAt(me.Position, me.Position + dir), 1 - math.exp(-dt * 16))
	end
	sent += dt
	if sent > 1 / 30 then
		sent = 0
		local go = hum.MoveDirection
		Net.Steer:FireServer(go.X, go.Z, dir.X, dir.Z)
	end
end

FightClient.backdrop = false -- true: the camera circles an arena whenever no fight is on

function FightClient.start(ended: (any) -> ())
	Hud.connect(press)
	Coach.connect(function() press("skip", true) end)
	Net.Events.OnClientEvent:Connect(onEvents)
	Net.Snapshot.OnClientEvent:Connect(onSnapshot)
	Net.Ground.OnClientEvent:Connect(function(b) if match then Ground.update(b) end end)
	Net.Match.OnClientEvent:Connect(function(kind, info)
		if kind == "start" then open(info)
		elseif kind == "lesson" and match then Coach.say(info)
		elseif kind == "end" and match then
			Coach.close()
			match.over = true
			local mine = match
			task.wait(2.6)
			if match ~= mine then return end
			FightClient.stop()
			Bus.fire("fight", "end", info)
			ended(info)
		end
	end)
	RunService.PreAnimation:Connect(predict)
	RunService:BindToRenderStep("Fight", Enum.RenderPriority.Camera.Value + 1, frame)
	task.spawn(Sfx.load)
end
return FightClient
