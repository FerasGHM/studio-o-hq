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
local Fight = require(ReplicatedStorage.Shared.Fight)
local Guess = require(ReplicatedStorage.Shared.Guess)
local Anim = require(script.Parent.Anim)
local Fx = require(script.Parent.Fx)
local MoveFx = require(script.Parent.MoveFx)
local Ground = require(script.Parent.Ground)
local Coach = require(script.Parent.Coach)
local Hud = require(script.Parent.Hud)
local Menu = require(script.Parent.Menu)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local match: any = nil
local guess: Guess.Guess? = nil -- shows your own moves before the server answers
local guarding = 0 -- when the guard button went down; 0 while it is up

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
	if kind == "guard" then guarding = if value then os.clock() else 0 end
	if guess then guess:press(kind, value, os.clock()) end
end
Hud.connect(press)
Coach.connect(function() press("skip", true) end)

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

local acting: { [number]: any } = {} -- the move each fighter is in the middle of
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
		local strike = not ultimate and not Moves.ById[e.move]
		local finisher = strike and string.sub(e.move, -1) == "4"
		if ultimate then
			Sfx.play(e.element .. "Gather", root.Position)
			Sfx.duck(e.startup + e.active + 0.6)
		else
			Sfx.play(if strike and not finisher then "swing" else "heavy", root.Position, if e.element == "Earth" then 0.82 elseif e.element == "Air" then 1.2 else 1)
			if strike then Sfx.play(e.element .. "Swing", root.Position) end
		end
		if Moves.ById[e.move] and e.id == match.you then Hud.moveName(e.name, Ui.TINT[e.element]) end
		if ultimate then
			Fx.flash(f.model, Ui.TINT[e.element], e.startup)
			MoveFx.gather(root, e.element, e.startup)
			Fx.punch(12)
		end
		-- The effect lands with the blow, unless the move was interrupted first.
		local token = {}
		acting[e.id] = token
		task.delay(e.startup, function()
			if acting[e.id] ~= token or not root.Parent then return end
			MoveFx.contact(e.move, e.air, root)
			if ultimate then Sfx.play(e.element .. "Ult", root.Position) elseif not strike then Sfx.play(e.move, root.Position) end
		end)
	end,
	reaction = function(e)
		local at = match.origin + Vector3.new(e.x, 0.6, e.z)
		MoveFx.wave(CFrame.new(at), e.element, 0.5, e.radius * 0.8, 0.7, 0.3)
		if e.counts.Douse or e.counts.Steam then Sfx.play("steam", at) end
		if e.radius >= 14 then Fx.kick(1) end
	end,
	hit = function(e)
		local f, from = match.fighters[e.id], match.fighters[e.from]
		local root = rootOf(e.id)
		if not root then return end
		acting[e.id] = nil
		local ultimate = Moves.Ultimates[e.element].id == e.move
		local stop = if ultimate then 0.09 elseif e.heavy then 0.13 else 0.06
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
		Fx.flash(f.model, Color3.new(1, 1, 1), 0.09)
		local source = rootOf(e.from)
		local away = if source then (root.Position - source.Position) * Vector3.new(1, 0, 1) else Vector3.zero
		MoveFx.impact(root.Position + Vector3.new(0, 0.6, 0) - (if away.Magnitude > 0.1 then away.Unit else Vector3.zero), away + Vector3.new(0, e.lift * 0.06, 0), e.element, e.heavy)
		Fx.number(root.Position, tostring(math.max(1, math.floor(e.damage + 0.5))), if e.id == match.you then Color3.fromRGB(255, 120, 110) else Ui.PAPER, e.heavy)
		-- Combos climb in pitch, so a long string can be heard building.
		Sfx.play(if e.heavy then "slam" else "punch", root.Position, math.min(1.3, 0.92 + e.combo * 0.03))
		-- The element that hit: a crackle, a splash, a crack or a slice.
		if not Moves.ById[e.move] then Sfx.play(e.element .. (if string.sub(e.move, -1) == "4" then "Heavy" else "Swing"), root.Position, 0.9) end
		if e.id == match.you or e.from == match.you then
			Fx.kick(if e.heavy then 0.7 else 0.25)
			Fx.punch(if e.heavy then 5 else 1.5)
		end
	end,
	perfect = function(e)
		local root = rootOf(e.id)
		if not root then return end
		Anim.play(match.fighters[e.id].model, "parry", 0.04, 0.1, 0.25)
		MoveFx.wave(root.CFrame * CFrame.new(0, 0.5, -1.5) * CFrame.Angles(math.pi / 2, 0, 0), "Air", 1, 6, 1, 0.3)
		Sfx.play("parry", root.Position)
		Fx.punch(6)
		if e.id == match.you then Hud.moveName("PERFECT GUARD", Ui.GOLD) end
	end,
	blocked = function(e)
		local root = rootOf(e.id)
		if root then MoveFx.sparks(root.CFrame * CFrame.new(0, 0.6, -1.6) * CFrame.Angles(0, math.pi, 0), "Air", 10, 40, 50); Sfx.play("block", root.Position) end
	end,
	guardbreak = function(e)
		local root = rootOf(e.id)
		if root then Anim.play(match.fighters[e.id].model, "broken", 0.08, 0.5, 0.5); acting[e.id] = nil; MoveFx.impact(root.Position, root.CFrame.LookVector, "Air", true); Fx.kick(0.8); Sfx.play("shatter", root.Position) end
	end,
	swap = function(e)
		local f, root = match.fighters[e.id], rootOf(e.id)
		Anim.element(f.model, e.element)
		if e.cancel then Anim.stop(f.model); acting[e.id] = nil end
		if root then
			Fx.flash(f.model, Ui.TINT[e.element], if e.cancel then 0.35 else 0.2)
			MoveFx.wave(CFrame.new(root.Position - Vector3.new(0, 2.6, 0)), e.element, 1, if e.cancel then 7 else 4, 0.7, 0.25)
			Sfx.play("swap", root.Position)
		end
		if e.id == match.you then Hud.element(e.element) end
	end,
	dash = function(e)
		local f = match.fighters[e.id]
		Anim.play(f.model, "dash", 0.05, 0.14, 0.14)
		Fx.trails(f.model, e.element, 0.22)
		acting[e.id] = nil
		local root = rootOf(e.id)
		if root then Sfx.play("dash", root.Position); MoveFx.jet(CFrame.lookAt(root.Position - Vector3.new(0, 2.4, 0), root.Position - Vector3.new(e.x, 2, e.z)), "Air", 4, 1.4, 16, 20, 0.3) end
	end,
	escape = function(e)
		local root = rootOf(e.id)
		Anim.stop(match.fighters[e.id].model)
		if root then MoveFx.wave(CFrame.new(root.Position), "Air", 1, 9, 1, 0.35); Fx.flash(match.fighters[e.id].model, Ui.PAPER, 0.4); Sfx.play("AirHeavy", root.Position, 1.2) end
	end,
	down = function(e)
		local root = rootOf(e.id)
		Anim.play(match.fighters[e.id].model, "lie", 0.06, 0.6, 0.3, true)
		if root then MoveFx.land(root.Position, true); Fx.kick(0.35); Sfx.play("fall", root.Position) end
	end,
	rise = function(e) Anim.play(match.fighters[e.id].model, "rise", 0.16, 0.06, 0.2) end,
	shot = function(e) Fx.shot(e.shot, match.origin + Vector3.new(e.x, e.y + 3, e.z), Vector3.new(e.dx, 0, e.dz), e.speed, e.element) end,
	shotend = function(e)
		local at = match.origin + Vector3.new(e.x, 2.6, e.z)
		local el = Fx.endShot(e.shot)
		if not el then return end
		Sfx.play(if el == "Fire" then "FirebombEnd" elseif el == "Earth" then "StoneShotEnd" else el .. "Heavy", at)
		MoveFx.sparks(CFrame.new(at) * CFrame.Angles(math.pi / 2, 0, 0), el, 16, 60, 80)
		if el == "Earth" then MoveFx.chips(at, Color3.fromRGB(120, 104, 88), 8, 26) else MoveFx.jet(CFrame.new(at) * CFrame.Angles(math.pi / 2, 0, 0), el, 12, 2.6, 22, 120, 0.4) end
	end,
	wall = function(e) local root = rootOf(e.id); Fx.kick(0.4); if root then Sfx.play("wall", root.Position) end end,
	ko = function(e)
		local f = match.fighters[e.id]
		Anim.play(f.model, "fly", 0.08, 0.3, 1, true)
		task.delay(0.55, function() Anim.play(f.model, "lie", 0.06, 0.6, 0.3, true) end)
		Anim.play(match.fighters[e.from].model, "win", 0.5, 0.4, 1, true)
		Fx.kick(1.4)
		Fx.punch(14)
		Hud.banner("K.O.", Ui.GOLD, 2.4)
		Sfx.play("ko")
		Sfx.music(nil)
	end,
}
local function show(e: any)
	local h = handlers[e.type]
	if not h then return end
	local good, err = pcall(h, e)
	if not good then warn("event", e.type, err) end
end
Net.Events.OnClientEvent:Connect(function(batch)
	if not match then return end
	for _, e in batch do
		if not (guess and guess:event(e, os.clock())) then show(e) end
	end
end)
RunService.PreAnimation:Connect(function()
	if not match or match.over or not guess then return end
	local model = match.fighters[match.you].model
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	local root = rootOf(match.you)
	if not hum or not root then return end
	local go = if hum.MoveDirection.Magnitude > 0.1 then hum.MoveDirection else root.CFrame.LookVector
	go = (go * Vector3.new(1, 0, 1)).Unit
	local e = guess:step(os.clock(), hum.FloorMaterial ~= Enum.Material.Air, go.X, go.Z)
	if e then
		show(e)
		-- Your own client moves your body, so a dash can also leave at once.
		if e.type == "dash" then Push.hit(model, go.X * Fight.K.DASH_SPEED, 0, go.Z * Fight.K.DASH_SPEED) end
	end
	if guess:refused(os.clock(), player:GetNetworkPing() * 2 + 0.25) then
		acting[match.you] = nil
		Anim.stop(model)
	end
end)
Net.Ground.OnClientEvent:Connect(function(b) if match then Ground.update(b) end end)
Net.Snapshot.OnClientEvent:Connect(function(s)
	if not match or not s[match.you] then return end
	local me, foe = s[match.you], s[3 - match.you]
	match.state = me.state
	if guess then
		guess:snapshot(me, os.clock())
		if guess.pending[1] then me.element = guess.element end -- a swap the server has not answered yet
	end
	Hud.snapshot(me, foe)
	-- Your own guard rises with the button; the server confirms within a few snapshots.
	local raised = guarding > 0 and me.state == "idle" and me.guard > 5 and os.clock() - guarding < 0.3
	for i, x in s do Anim.guard(match.fighters[i].model, x.state == "guard" or (i == match.you and raised)) end
end)

-- Jumps and landings, read from the body itself because a jump never reaches the rules.
local function footfall(model: Model, you: boolean)
	local hum, root = model:WaitForChild("Humanoid") :: Humanoid, model:WaitForChild("HumanoidRootPart") :: BasePart
	if you then
		hum.Jumping:Connect(function(on) if on then Sfx.play("jump", root.Position) end end)
	end
	-- Roblox plays its own jump and landing on top; footsteps stay.
	for _, name in { "Jumping", "Landing" } do
		task.spawn(function()
			local s = root:WaitForChild(name, 5)
			if s and s:IsA("Sound") then s.Volume = 0 end
		end)
	end
	local up = false
	local con: RBXScriptConnection
	con = RunService.Heartbeat:Connect(function()
		if not match or not root:IsDescendantOf(workspace) then con:Disconnect(); return end
		local y = root.Position.Y - match.origin.Y
		if y > 5 then up = true elseif up and y < 3.6 then up = false; Sfx.play("land", root.Position) end
	end)
end

Net.Match.OnClientEvent:Connect(function(kind, info)
	if kind == "start" then
		match = info
		guarding = 0
		guess = Guess.new(info.you, info.fighters[info.you].elements[1], info.fighters[info.you].loadout)
		Menu.hide()
		coreGui(false)
		Ground.build(info.origin, Map.baseAt)
		Sfx.music(nil)
		Hud.open(info)
		for i, f in info.fighters do
			if f.model then
				Anim.attach(f.model, f.elements[1])
				footfall(f.model, i == info.you)
				Fx.outline(f.model, if i == info.you then Color3.new(1, 1, 1) else Color3.fromRGB(255, 96, 80))
			end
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
				Sfx.play("count")
				task.wait(1)
			end
			Hud.banner("FIGHT!", Ui.GOLD, 0.8)
			Sfx.play("fight")
			Sfx.music("fight")
		end)
	elseif kind == "lesson" and match then
		Coach.say(info)
	elseif kind == "end" and match then
		Coach.close()
		match.over = true
		local mine = match
		task.wait(2.6)
		if match ~= mine then return end
		match, guess = nil, nil
		Hud.close()
		for _, f in mine.fighters do if f.model then Anim.detach(f.model); Fx.unline(f.model); Push.detach(f.model) end end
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
		workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(math.cos(a) * 50, 15, math.sin(a) * 50), Vector3.new(0, 13, 0))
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
	local back = math.clamp(3 + flat.Magnitude * 0.7, 5.5, 26)
	-- Up close it swings out to the side, so your own back never hides the opponent.
	local out = 7 + 3.5 * math.clamp(1 - (flat.Magnitude - 4) / 14, 0, 1)
	local want = me.Position - dir * back + side * out + Vector3.new(0, 2.6 + flat.Magnitude * 0.14, 0)
	want -= match.origin
	want = Vector3.new(math.clamp(want.X, -72, 72), want.Y, math.clamp(want.Z, -72, 72)) + match.origin
	camPos = if camPos then camPos:Lerp(want, 1 - math.exp(-dt * 7)) else want
	cam.CFrame = CFrame.lookAt(camPos :: Vector3, me.Position:Lerp(foe.Position, 0.45) + Vector3.new(0, 1, 0) + side * 2) -- a little left of centre, clear of the buttons
	Ground.see(cam.CFrame.Position, me.Position, foe.Position)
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
task.spawn(Sfx.load)
Menu.boot()
