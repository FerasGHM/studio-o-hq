--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Moves = require(ReplicatedStorage.Shared.Moves)
local Map = require(ReplicatedStorage.Shared.Map)
local Net = require(ReplicatedStorage.Shared.Net)
local Push = require(ReplicatedStorage.Shared.Push)
local Anim = require(script.Parent.Anim)
local Fx = require(script.Parent.Fx)
local Ground = require(script.Parent.Ground)
local Hud = require(script.Parent.Hud)
local Menu = require(script.Parent.Menu)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local match: any = nil

local function rootOf(id: number): BasePart?
	local f = match and match.fighters[id]
	return if f and f.model and f.model.Parent then f.model:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end

local function press(kind: string, value: any)
	if not match or match.over then return end
	if kind == "jump" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.FloorMaterial ~= Enum.Material.Air and (match.state == "idle" or match.state == nil) then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
		return
	end
	Net.Press:FireServer(kind, value)
end
Hud.connect(press)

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

local handlers: { [string]: (any) -> () } = {
	impulse = function(e)
		if e.id ~= match.you then return end
		Push.hit(match.fighters[e.id].model, e.x, e.y, e.z)
	end,
	move = function(e)
		local f, root = match.fighters[e.id], rootOf(e.id)
		if not root then return end
		Anim.move(f.model, e.move, e.air, e.startup, e.active, e.recovery)
		Fx.trails(f.model, e.element, e.startup + e.active + 0.08)
		local ultimate = Moves.Ultimates[e.element].id == e.move
		Fx.sound(if ultimate or Moves.ById[e.move] then "heavy" else "swing", root.Position, if e.element == "Earth" then 0.8 elseif e.element == "Air" then 1.25 else 1)
		if Moves.ById[e.move] and e.id == match.you then Hud.moveName(e.name, Ui.TINT[e.element]) end
		if ultimate then
			Fx.flash(f.model, Ui.TINT[e.element], e.startup)
			Fx.ring(root.Position - Vector3.new(0, 2.6, 0), e.element, 14, e.startup)
			Fx.punch(12)
		end
	end,
	reaction = function(e)
		local at = match.origin + Vector3.new(e.x, 0.6, e.z)
		Fx.ring(at, e.element, e.radius, 0.35)
		Fx.burst(at + Vector3.new(0, 1.5, 0), e.element, math.clamp(e.radius * 0.45, 2, 7), math.clamp(e.radius * 2, 8, 34))
		if e.element == "Earth" then Fx.rubble(at, e.radius, math.clamp(math.floor(e.radius), 5, 16)) end
		if e.element == "Water" then Fx.sound("water", at, 1) end
		if e.radius >= 14 then Fx.kick(1) end
	end,
	hit = function(e)
		local f, from = match.fighters[e.id], match.fighters[e.from]
		local root = rootOf(e.id)
		if not root then return end
		local stop = if e.heavy then 0.11 else 0.055
		-- A knockdown stays airborne until the "down" event lays the body on the floor.
		if e.down then
			Anim.play(f.model, "fly", 0.06, 0.4, 0.4, true)
		elseif e.lift > 24 then
			Anim.play(f.model, "launch", 0.07, 0.35, math.max(0.3, e.stun))
		else
			Anim.play(f.model, if e.heavy then "gut" elseif e.combo % 2 == 1 then "hurtR" else "hurtL", 0.05, 0.1, math.max(0.25, e.stun - 0.15))
		end
		Anim.freeze(f.model, stop, if e.heavy then 0.35 else 0.18, 0.045)
		Anim.freeze(from.model, stop)
		Fx.flash(f.model, Color3.new(1, 1, 1), 0.14)
		Fx.burst(root.Position, e.element, if e.heavy then 4 else 2.4, if e.heavy then 22 else 11)
		Fx.number(root.Position, tostring(math.max(1, math.floor(e.damage + 0.5))), if e.id == match.you then Color3.fromRGB(255, 120, 110) else Ui.PAPER, e.heavy)
		Fx.sound("hit", root.Position, math.min(1.5, 0.8 + e.combo * 0.04))
		if e.id == match.you or e.from == match.you then
			Fx.kick(if e.heavy then 0.7 else 0.25)
			Fx.punch(if e.heavy then 5 else 1.5)
		end
	end,
	perfect = function(e)
		local root = rootOf(e.id)
		if not root then return end
		Anim.play(match.fighters[e.id].model, "parry", 0.04, 0.1, 0.25)
		Fx.ring(root.Position, "Air", 9, 0.3)
		Fx.sound("ping", root.Position, 1.4)
		Fx.punch(6)
		if e.id == match.you then Hud.moveName("PERFECT GUARD", Ui.GOLD) end
	end,
	blocked = function(e)
		local root = rootOf(e.id)
		if root then Fx.burst(root.Position + root.CFrame.LookVector * 2, "Earth", 1.4, 8); Fx.sound("hit", root.Position, 0.6) end
	end,
	guardbreak = function(e)
		local root = rootOf(e.id)
		if root then Anim.play(match.fighters[e.id].model, "broken", 0.08, 0.5, 0.5); Fx.ring(root.Position, "Fire", 10, 0.35); Fx.kick(0.8) end
	end,
	swap = function(e)
		local f, root = match.fighters[e.id], rootOf(e.id)
		Anim.element(f.model, e.element)
		if e.cancel then Anim.stop(f.model) end
		if root then
			Fx.flash(f.model, Ui.TINT[e.element], if e.cancel then 0.35 else 0.2)
			Fx.ring(root.Position - Vector3.new(0, 2.6, 0), e.element, if e.cancel then 8 else 5, 0.25)
			Fx.sound("swap", root.Position, 1.2)
		end
		if e.id == match.you then Hud.element(e.element) end
	end,
	dash = function(e)
		local f = match.fighters[e.id]
		Anim.play(f.model, "dash", 0.05, 0.14, 0.14)
		Fx.trails(f.model, e.element, 0.22)
	end,
	escape = function(e)
		local root = rootOf(e.id)
		Anim.stop(match.fighters[e.id].model)
		if root then Fx.ring(root.Position, "Air", 12, 0.35); Fx.flash(match.fighters[e.id].model, Ui.PAPER, 0.4) end
	end,
	down = function(e)
		local root = rootOf(e.id)
		Anim.play(match.fighters[e.id].model, "lie", 0.06, 0.6, 0.3, true)
		if root then Fx.rubble(root.Position - Vector3.new(0, 2.5, 0), 6, 7); Fx.kick(0.3) end
	end,
	rise = function(e) Anim.play(match.fighters[e.id].model, "rise", 0.16, 0.06, 0.2) end,
	shot = function(e) Fx.shot(e.shot, match.origin + Vector3.new(e.x, e.y + 3, e.z), Vector3.new(e.dx, 0, e.dz), e.speed, e.element) end,
	shotend = function(e) Fx.endShot(e.shot, match.origin + Vector3.new(e.x, 3, e.z), e.hit) end,
	wall = function() Fx.kick(0.4) end,
	ko = function(e)
		local f = match.fighters[e.id]
		Anim.play(f.model, "fly", 0.08, 0.3, 1, true)
		task.delay(0.55, function() Anim.play(f.model, "lie", 0.06, 0.6, 0.3, true) end)
		Anim.play(match.fighters[e.from].model, "win", 0.5, 0.4, 1, true)
		Fx.kick(1.4)
		Fx.punch(14)
		Hud.banner("K.O.", Ui.GOLD, 2.4)
	end,
}
Net.Events.OnClientEvent:Connect(function(batch)
	if not match then return end
	for _, e in batch do
		local h = handlers[e.type]
		if h then
			local good, err = pcall(h, e)
			if not good then warn("event", e.type, err) end
		end
	end
end)
Net.Ground.OnClientEvent:Connect(function(b) if match then Ground.update(b) end end)
Net.Snapshot.OnClientEvent:Connect(function(s)
	if not match or not s[match.you] then return end
	local me, foe = s[match.you], s[3 - match.you]
	match.state = me.state
	Hud.snapshot(me, foe)
	for i, x in s do Anim.guard(match.fighters[i].model, x.state == "guard") end
end)

Net.Match.OnClientEvent:Connect(function(kind, info)
	if kind == "start" then
		match = info
		Menu.hide()
		coreGui(false)
		Ground.build(info.origin, Map.baseAt)
		Hud.open(info)
		for _, f in info.fighters do
			if f.model then Anim.attach(f.model, f.elements[1]) end
		end
		local mine = info.fighters[info.you].model
		if mine then Push.attach(mine, info.fighters[3 - info.you].model) end
		local touch = player.PlayerGui:FindFirstChild("TouchGui")
		local jump = touch and touch:FindFirstChild("JumpButton", true)
		if jump then (jump :: any).Visible = false end
		task.spawn(function()
			local mine = info
			for n = info.countdown, 1, -1 do
				if match ~= mine then return end
				Hud.banner(tostring(n), Ui.PAPER, 0.8)
				task.wait(1)
			end
			Hud.banner("FIGHT!", Ui.GOLD, 0.8)
		end)
	elseif kind == "end" and match then
		match.over = true
		local mine = match
		task.wait(2.6)
		if match ~= mine then return end
		match = nil
		Hud.close()
		for _, f in mine.fighters do if f.model then Anim.detach(f.model); Push.detach(f.model) end end
		coreGui(true)
		Menu.result(info)
	end
end)

-- Duel camera: behind you, always framing the opponent, so thumbs never aim.
local camPos: Vector3? = nil
local sent = 0
RunService:BindToRenderStep("Duel", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not match then
		-- Behind the menus the camera circles the arena.
		camPos = nil
		local a = os.clock() * 0.06
		workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
		workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(math.cos(a) * 46, 24, math.sin(a) * 46), Vector3.new(0, 7, 0))
		return
	end
	local me, foe = rootOf(match.you), rootOf(3 - match.you)
	if not me or not foe then return end
	local hum = (me.Parent :: Instance):FindFirstChildOfClass("Humanoid") :: Humanoid
	local flat = (foe.Position - me.Position) * Vector3.new(1, 0, 1)
	local dir = if flat.Magnitude > 0.5 then flat.Unit else me.CFrame.LookVector
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local side = dir:Cross(Vector3.yAxis)
	local back = math.clamp(6.5 + flat.Magnitude * 0.45, 8.5, 24)
	-- Up close it swings out to the side, so your own back never hides the opponent.
	local out = 3.5 + 4.5 * math.clamp(1 - (flat.Magnitude - 4) / 14, 0, 1)
	local want = me.Position - dir * back + side * out + Vector3.new(0, 3.8 + flat.Magnitude * 0.13, 0)
	want -= match.origin
	want = Vector3.new(math.clamp(want.X, -72, 72), want.Y, math.clamp(want.Z, -72, 72)) + match.origin
	camPos = if camPos then camPos:Lerp(want, 1 - math.exp(-dt * 7)) else want
	cam.CFrame = CFrame.lookAt(camPos :: Vector3, me.Position:Lerp(foe.Position, 0.45) + Vector3.new(0, 1.2, 0))
	hum.AutoRotate = false
	if match.state ~= "stun" and match.state ~= "knocked" and match.state ~= "down" and not match.over then
		me.CFrame = me.CFrame:Lerp(CFrame.lookAt(me.Position, me.Position + dir), 1 - math.exp(-dt * 16))
	end
	sent += dt
	if sent > 1 / 30 then
		sent = 0
		Net.Steer:FireServer(hum.MoveDirection.X, hum.MoveDirection.Z, dir.X, dir.Z)
	end
end)
Ground.build(Vector3.zero, Map.baseAt) -- the arena behind the menu
Menu.boot()
