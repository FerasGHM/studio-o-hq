--!strict
-- Trying moves on a practice dummy, on this device only: nothing here reaches the server or the save.
-- It runs the real fight rules (rules/Fight) and the real effects (fx/Show), so what a player tries is
-- exactly what they get in a battle. Energy and the ultimate are always full, cooldowns are short.
--   Trial.open(origin, dummies, actors)   origin: the floor in the middle; actors show moves by themselves
--   Trial.hold(skills, ult, lead)         what the buttons do; shows them. Trial.hold(nil) hides them
--   Trial.watch(id, at, facing)           the player's own body shows one move on the nearest dummy
--   Trial.teach(kit, drill, each)         the battle's own buttons and a dummy that fights back, for School
--   Trial.close()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Push = require(Shared.body.Push)
local Arena = require(Shared.rules.Arena)
local Fight = require(Shared.rules.Fight)
local Moves = require(Shared.rules.Moves)
local Client = script.Parent.Parent
local Cine = require(Client.fx.Cine)
local Camera = require(Client.fx.Camera)
local Director = require(Client.fx.Director)
local Show = require(Client.fx.Show)
local Text = require(Shared.api.Text)
local Ui = require(Client.common.Ui)
local Hud = require(Client.common.Hud)
local Trial = {}
local STEP, CELLS = 1 / 60, 24
local SHORT = 1.2 -- the longest cooldown while practising
local NEAR, FAR = 22, 74 -- how far the lesson's camera may stand from the ring: clear of gate and altar; an ultimate's scene needs more
local HOME = 2.2 -- seconds without a hit after which a dummy walks back
local player = Players.LocalPlayer

export type Dummy = { model: Model, at: CFrame }
export type Actor = { model: Model, element: string }
type Bench = {
	origin: Vector3, fight: Fight.Fight, arena: Arena.Arena, body: Model, dummies: { Dummy }, actors: { Actor }, inputs: { [number]: any }, acc: number,
	calm: { number }, walls: { [number]: BasePart }, show: { { t: number, at: number } }, gone: boolean,
	teach: Teach?,
}
type Teach = { drill: { drill: string }, each: (any, { any }, any, number) -> (), rest: number }
local now: Bench? = nil
local moved = -100 -- when the player last used a move
local holding: { skills: { string }, ult: string?, lead: string }? = nil
local listeners: { (boolean) -> () } = {}
Trial.used = {} :: { [string]: number } -- how often each move was used, for the first five minutes

-- Called with true when the practice buttons appear and false when they go.
function Trial.onChange(fn: (boolean) -> ()) table.insert(listeners, fn) end

local function rootOf(m: Model?): BasePart? return if m and m.Parent then m:FindFirstChild("HumanoidRootPart") :: BasePart? else nil end
local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end

local function nearest(b: Bench, far: number): (number?, Vector3)
	local me = rootOf(b.body)
	local best, dir, near = nil, Vector3.zAxis, far
	if not me then return nil, dir end
	for i, d in b.dummies do
		local root = rootOf(d.model)
		local to = if root then flat(root.Position - me.Position) else nil
		if to and to.Magnitude < near and to.Magnitude > 0.1 then best, near, dir = i + 1, to.Magnitude, to.Unit end
	end
	return best, dir
end

---------------------------------------------------------------- The dummy that fights back, and the battle's screen
local JAB, CLOSE = 1.8, 5.5
local function spar(b: Bench, t: Teach, dt: number)
	local me, foe = rootOf(b.body), rootOf(b.dummies[1].model)
	if not me or not foe then return end
	local _, dir = nearest(b, 200)
	local mine, its = b.inputs[1], b.inputs[2]
	local hum = b.body:FindFirstChildOfClass("Humanoid") :: Humanoid
	mine.moveX, mine.moveZ, mine.faceX, mine.faceZ = hum.MoveDirection.X, hum.MoveDirection.Z, dir.X, dir.Z
	its.faceX, its.faceZ, its.strike = -dir.X, -dir.Z, nil
	local kind = t.drill.drill
	if kind == "stand" then t.rest = 1; return end
	b.calm[1] = 0 -- it does not walk home now
	if b.fight.fighters[2].state ~= "idle" then return end
	t.rest -= dt
	if flat(foe.Position - me.Position).Magnitude > CLOSE then
		foe.CFrame = CFrame.lookAt(foe.Position, foe.Position - dir) + -dir * math.min(dt, 0.1) * 12
	elseif kind == "combo" or t.rest <= 0 then
		t.rest = JAB
		its.strike = true
	end
end
local function shown(f: any): any
	return { hp = f.hp, maxHp = f.maxHp, energy = f.energy, guard = f.guard, ult = f.ult, state = f.state, element = f.element, set = f.set, combo = f.comboHits,
		dash = f.dashCd, escape = f.escapeCd, swap = f.swapCd, cds = f.cds, ready = f.escapeCd <= 0 }
end

---------------------------------------------------------------- The fight itself
local function wallAt(b: Bench, cell: number, up: boolean)
	local old = b.walls[cell]
	if old then old:Destroy(); b.walls[cell] = nil end
	if not up then b.arena.cells[cell].wall = 0; return end
	local x, z = b.arena:centre(cell)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.Color, p.Material = true, Vector3.new(4.2, 9, 4.2), Color3.fromRGB(150, 118, 86), Enum.Material.Slate
	p.CFrame = CFrame.new(b.origin + Vector3.new(x, 4, z)) * CFrame.Angles(0, cell % 7 * 0.2, 0)
	p.Parent = workspace
	b.walls[cell] = p
	task.delay(4, function() if b.walls[cell] == p then wallAt(b, cell, false) end end)
end

local function take(b: Bench, e: any)
	if e.type == "impulse" then
		local model = if e.id == 1 then b.body else b.dummies[e.id - 1].model
		local by = e.from and (if e.from == 1 then b.body else b.dummies[e.from - 1] and b.dummies[e.from - 1].model)
		Push.hit(model, e.x, e.y, e.z, by, e.pull)
		return
	end
	if e.type == "wall" then for _, c in e.cells do wallAt(b, c, true) end
	elseif e.type == "wallbreak" then wallAt(b, e.cell, false)
	elseif e.type == "hit" and e.id > 1 then b.calm[e.id - 1] = 0
	elseif e.type == "move" and e.id == 1 then moved = os.clock(); Trial.used[e.move] = (Trial.used[e.move] or 0) + 1 end
	Show.event(e)
end

local function pull(b: Bench)
	for i, f in b.fight.fighters do
		local model = if i == 1 then b.body else b.dummies[i - 1].model
		local root = rootOf(model)
		if not root then continue end
		local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
		local p = root.Position - b.origin
		f.x, f.z, f.y = p.X, p.Z, math.max(0, p.Y - 3)
		f.grounded = hum.FloorMaterial ~= Enum.Material.Air or p.Y < 3.4
	end
end

local function step(b: Bench, dt: number)
	if not b.body.Parent then Trial.close(); return end
	b.acc = math.min(b.acc + dt, 0.1)
	pull(b)
	local me = b.fight.fighters[1]
	if b.teach then spar(b, b.teach, dt) end
	while b.acc >= STEP do
		b.acc -= STEP
		for _, f in b.fight.fighters do
			f.hp, f.energy, f.guard, f.ult = Fight.K.HP, Fight.K.ENERGY, Fight.K.GUARD, Fight.K.ULT_MAX
			for id, left in f.cds do f.cds[id] = math.min(left, SHORT) end
		end
		local ev = b.fight:step(STEP, b.inputs)
		for _, q in b.inputs do q.strike, q.dash, q.ult, q.skill = nil, nil, nil, nil end
		for _, e in ev do take(b, e) end
		if b.teach then
			b.teach.each(b.fight, ev, b.inputs[1], STEP)
			if now ~= b then return end -- that was the last step
		end
	end
	if b.teach then Hud.snapshot(shown(me), shown(b.fight.fighters[2])) end
	table.clear(b.arena.dirty)

	local hum, root = b.body:FindFirstChildOfClass("Humanoid"), rootOf(b.body)
	if hum and root then
		local busy = me.state ~= "idle"
		hum.WalkSpeed = 22 * b.fight:speed(me)
		hum.AutoRotate = not busy and not b.teach
		if busy and me.state ~= "dash" then root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, root.Position + Vector3.new(me.fx, 0, me.fz)), 0.5) end
	end
	for i, d in b.dummies do
		b.calm[i] += dt
		local r, f = rootOf(d.model), b.fight.fighters[i + 1]
		if r and b.calm[i] > HOME and f.state == "idle" and not Push.active(d.model) and not Cine.active() then
			local away = r.Position - d.at.Position
			if away.Magnitude > 60 or away.Y < -6 then d.model:PivotTo(d.at)
			elseif flat(away).Magnitude > 0.3 then r.CFrame = r.CFrame:Lerp(d.at + Vector3.new(0, r.Position.Y - d.at.Position.Y, 0), 1 - math.exp(-dt * 7)) end
		end
	end
	-- The fighters on the stands: four strikes, then each skill, one after another.
	for i, a in b.actors do
		local s = b.show[i]
		s.t -= dt
		if s.t > 0 then continue end
		local list = Moves.Skills[a.element]
		local m: Moves.Move = if s.at <= 4 then Moves.Strikes[a.element][s.at] else list[s.at - 4]
		if not m.defend then
			Show.event({ type = "move", id = #b.dummies + 1 + i, move = m.id, name = m.name, element = a.element, startup = m.startup, active = m.active, recovery = m.recovery, air = false })
		end
		s.t = if s.at < 4 then m.startup + m.active + m.recovery else 1.35
		s.at = s.at % 7 + 1
	end
end

-- The guide is seen as a battle is: always turned to the dummy, and the body with it.
local function follow(b: Bench, dt: number)
	local me, foe, hum = rootOf(b.body), rootOf(b.dummies[1].model), b.body:FindFirstChildOfClass("Humanoid")
	if not me or not foe or not hum then return end
	Director.reach = if Cine.active() then FAR else NEAR
	local dir = Camera.fight(me, foe, b.origin, dt, Hud.clear())
	hum.AutoRotate = false
	if b.fight.fighters[1].state == "idle" then me.CFrame = me.CFrame:Lerp(CFrame.lookAt(me.Position, me.Position + dir), 1 - math.exp(-dt * 16)) end
end
-- An ultimate's scene films itself; the lobby's own camera waits.
local before: { cf: CFrame, kind: Enum.CameraType }? = nil
local function film(dt: number)
	local cam = workspace.CurrentCamera
	local b = now
	if b and b.teach then follow(b, dt); return end
	if b and (Cine.active() or (before and Director.busy())) then
		if not before then before = { cf = cam.CFrame, kind = cam.CameraType } end
		local home = before :: { cf: CFrame, kind: Enum.CameraType }
		cam.CameraType = Enum.CameraType.Scriptable
		local me = rootOf(b.body)
		local id, dir = nearest(b, 200)
		local foe = if id then rootOf(b.dummies[id - 1].model) else nil
		if me and foe then
			cam.CFrame = Director.frame(home.cf, { me = me.Position, foe = foe.Position, dir = dir, side = dir:Cross(Vector3.yAxis), gap = flat(foe.Position - me.Position).Magnitude, origin = b.origin }, dt)
		end
	elseif before then
		cam.CameraType = before.kind
		if before.kind == Enum.CameraType.Scriptable then cam.CFrame = before.cf end
		before = nil
	end
end
RunService:BindToRenderStep("Trial", Enum.RenderPriority.Camera.Value + 2, film)
RunService.Heartbeat:Connect(function(dt) if now then step(now, dt) end end)

local function press(kind: string, value: any)
	local b = now
	if not b then return end
	local hum, root = b.body:FindFirstChildOfClass("Humanoid"), rootOf(b.body)
	if not hum or not root then return end
	if kind == "jump" then
		if hum.FloorMaterial ~= Enum.Material.Air then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
		return
	end
	local q = b.inputs[1]
	local _, dir = nearest(b, 45)
	local id = nearest(b, 45)
	if not id then dir = flat(root.CFrame.LookVector).Unit end
	local go = hum.MoveDirection
	q.moveX, q.moveZ, q.faceX, q.faceZ = go.X, go.Z, dir.X, dir.Z
	if kind == "guard" and value ~= true then value = nil end
	q[kind] = value
end
Trial.press = press
-- While a move is running, and a moment after it.
function Trial.busy(): boolean
	local b = now
	return b ~= nil and (b.fight.fighters[1].state ~= "idle" or Cine.active() or Push.active(b.body) or os.clock() - moved < 1.5)
end

---------------------------------------------------------------- Buttons
local gui: ScreenGui? = nil
local CONDENSED = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
-- Roblox's jump arrow lies under STRIKE and comes back whenever TouchGui is rebuilt or the character changes, so
-- while practising it is put away again each time it shows (client/common/FightClient does the same in a match).
local arrows: { [Instance]: RBXScriptConnection } = {}
local function arrow(b: Instance)
	if b.Name ~= "JumpButton" or not b:IsA("GuiObject") or arrows[b] then return end
	arrows[b] = b:GetPropertyChangedSignal("Visible"):Connect(function() if holding and b.Visible then b.Visible = false end end)
	b.Destroying:Connect(function() arrows[b] = nil end)
	if holding then b.Visible = false end
end
local function jumpButton(shown: boolean)
	for _, b in player.PlayerGui:GetDescendants() do arrow(b) end
	for b in arrows do (b :: GuiObject).Visible = shown end
end
player:WaitForChild("PlayerGui").DescendantAdded:Connect(arrow)
local function draw()
	if gui then gui:Destroy(); gui = nil end
	local h = holding
	jumpButton(h == nil)
	for _, fn in listeners do fn(h ~= nil) end
	if not h or (now and (now :: Bench).teach) then return end
	local g = Ui.make("ScreenGui", player.PlayerGui, { Name = "Trial", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 3 })
	gui = g
	local pad = Ui.make("Frame", g, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(440, 340) })
	Ui.scale(pad, 0.74)
	local touch = UserInputService.TouchEnabled
	local function round(x: number, y: number, d: number, label: string, key: string, tint: Color3, kind: string, value: any)
		local b = Ui.make("TextButton", pad, { Name = label, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -x, 1, -y), Size = UDim2.fromOffset(d, d), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.1, Text = "", AutoButtonColor = true })
		Ui.round(b, 0.5)
		Ui.line(b, tint, 3)
		local longest = 1
		for word in string.gmatch(label, "%S+") do longest = math.max(longest, #word) end
		Ui.text(b, (string.gsub(label, " ", "\n")), math.min(d * 0.23, (d - 12) / (longest * 0.5)), { Size = UDim2.fromScale(1, 1), TextWrapped = false, FontFace = CONDENSED })
		if not touch then Ui.text(b, key, 14, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 0.97), TextColor3 = Ui.GOLD }) end
		b.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then press(kind, value) end
		end)
	end
	local tint = Ui.TINT[h.lead]
	round(98, 98, 124, Text.get("lobby.strike"), Text.get("lobby.click"), Ui.PAPER, "strike", true)
	if touch then round(226, 64, 80, Text.get("lobby.jump"), "", Ui.PAPER, "jump", true) end
	local spots = { { 190, 178 }, { 82, 226 }, { 292, 142 } }
	for i, id in h.skills do
		round(spots[i][1], spots[i][2], 98, Moves.ById[id].name, ({ "E", "R", "C" })[i], tint, "skill", i)
	end
	if h.ult then round(196, 284, 98, Moves.ById[h.ult].name, "G", Ui.GOLD, "ult", true) end
end

local KEY: { [Enum.KeyCode]: { any } } = {
	[Enum.KeyCode.E] = { "skill", 1 }, [Enum.KeyCode.R] = { "skill", 2 }, [Enum.KeyCode.C] = { "skill", 3 }, [Enum.KeyCode.G] = { "ult", true }, [Enum.KeyCode.Q] = { "dash", true },
	[Enum.KeyCode.ButtonX] = { "strike", true }, [Enum.KeyCode.ButtonB] = { "dash", true }, [Enum.KeyCode.ButtonY] = { "skill", 1 }, [Enum.KeyCode.ButtonR1] = { "skill", 2 }, [Enum.KeyCode.ButtonR2] = { "skill", 3 }, [Enum.KeyCode.ButtonR3] = { "ult", true },
}
local TEACH: { [Enum.KeyCode]: { any } } = {
	[Enum.KeyCode.F] = { "guard", true }, [Enum.KeyCode.ButtonL2] = { "guard", true }, [Enum.KeyCode.One] = { "swap", 1 }, [Enum.KeyCode.Two] = { "swap", 2 },
	[Enum.KeyCode.DPadLeft] = { "swap", 1 }, [Enum.KeyCode.DPadRight] = { "swap", 2 },
}
UserInputService.InputEnded:Connect(function(i) if now and now.teach and (i.KeyCode == Enum.KeyCode.F or i.KeyCode == Enum.KeyCode.ButtonL2) then press("guard", false) end end)
UserInputService.InputBegan:Connect(function(i, handled)
	if handled or not now or not holding then return end
	if (now :: Bench).teach and TEACH[i.KeyCode] then press(TEACH[i.KeyCode][1], TEACH[i.KeyCode][2]); return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 then press("strike", true); return end
	local k = KEY[i.KeyCode]
	if k and not (k[1] == "ult" and not (holding :: any).ult) then press(k[1], k[2]) end
end)

---------------------------------------------------------------- For the rest of the lobby
function Trial.open(origin: Vector3, dummies: { Dummy }, actors: { Actor }?)
	Trial.close()
	local body = player.Character
	if not body or not rootOf(body) or #dummies == 0 then return end
	local arena = Arena.new(CELLS, CELLS, function() return "Stone" end)
	local rng = Random.new()
	local fight = Fight.new(arena, function() return rng:NextNumber() end)
	fight.edge = math.huge
	local first = Moves.ELEMENTS[1]
	local function kit(e: string): any return { sets = { { skills = {}, ult = "", lead = e } } } end
	local b: Bench = { origin = origin, fight = fight, arena = arena, body = body, dummies = dummies, actors = actors or {}, inputs = {}, acc = 0, calm = {}, walls = {}, show = {}, gone = false }
	local fighters: { [number]: any } = {}
	local function join(id: number, team: number, model: Model, e: string)
		fighters[id] = { id = id, team = team, model = model, elements = { e }, name = "" }
	end
	fight:add(1, kit(first))
	join(1, 1, body, first)
	b.inputs[1] = { moveX = 0, moveZ = 0, faceX = 0, faceZ = 1 }
	Push.attach(body, nil)
	for i, d in dummies do
		fight:add(2, kit("Earth"))
		join(i + 1, 2, d.model, "Earth")
		b.inputs[i + 1] = { moveX = 0, moveZ = 0, faceX = d.at.LookVector.X, faceZ = d.at.LookVector.Z }
		b.calm[i] = HOME
		Push.attach(d.model, body)
	end
	for i, a in b.actors do
		join(#dummies + 1 + i, 1, a.model, a.element)
		b.show[i] = { t = i * 0.8, at = 1 }
	end
	now = b
	Show.open({ you = 1, fighters = fighters, origin = origin })
end

function Trial.hold(skills: { string }?, ult: string?, lead: string?)
	local b = now
	if not b or not skills or not lead then
		if holding then holding = nil; draw() end
		return
	end
	holding = { skills = skills, ult = ult, lead = lead }
	local f = b.fight.fighters[1]
	f.sets[1] = { skills = skills, ult = ult or "", lead = lead }
	if f.state == "idle" then f.element = lead end
	table.clear(Trial.used)
	Show.event({ type = "attune", id = 1, element = lead })
	draw()
end

-- After Trial.open with one dummy. `each` gets every step of the fight: fight, events, the player's input, seconds.
function Trial.teach(kit: any, drill: { drill: string }, each: (any, { any }, any, number) -> ())
	local b = now
	if not b then return end
	b.teach = { drill = drill, each = each, rest = 1 }
	local f = b.fight.fighters[1]
	f.sets, f.set, f.element = kit.sets, 1, kit.sets[1].lead
	holding = { skills = kit.sets[1].skills, ult = kit.sets[1].ult, lead = f.element }
	draw()
	Show.event({ type = "attune", id = 1, element = f.element })
	Hud.connect(press)
	Hud.open({ you = 1, mode = "pc", rounds = 1, wins = { 0, 0 }, simple = true, fighters = {
		{ id = 1, team = 1, name = player.DisplayName, model = b.body, kit = kit },
		{ id = 2, team = 2, name = "", bot = true, level = 0, model = b.dummies[1].model, kit = { sets = {} } },
	} })
	Hud.target({ id = 2, name = "", bot = true, level = 0 })
end

-- How far from the dummy a move looks best.
local function room(m: Moves.Move): number
	if m.defend then return 5 end
	if m.shape.kind == "proj" then return 17 end
	return math.clamp(m.shape.range * 0.7 + (m.travel or 0) * m.active * 0.5, 5, 18)
end
-- `line` points from the dummy to where the player stands.
function Trial.watch(id: string, which: number, line: Vector3)
	local b = now
	local m = Moves.ById[id]
	if not b or not m or Cine.active() then return end
	local d, root = b.dummies[which], rootOf(b.body)
	if not d or not root then return end
	local at = d.at.Position + line.Unit * room(m)
	d.model:PivotTo(CFrame.lookAt(d.at.Position, Vector3.new(at.X, d.at.Position.Y, at.Z)))
	b.body:PivotTo(CFrame.lookAt(at, Vector3.new(d.at.Position.X, at.Y, d.at.Position.Z)))
	pull(b)
	for _, i in { 1, which + 1 } do
		local f = b.fight.fighters[i]
		b.fight:respawn(i, f.x, f.z)
		f.invuln = 0
		Show.stop(i)
	end
	table.clear(b.fight.waiting)
	local f = b.fight.fighters[1]
	local face = -line.Unit
	f.sets[1] = { skills = if m.ultimate then {} else { id }, ult = if m.ultimate then id else "", lead = m.element }
	f.element = m.element
	b.calm[which] = 0
	task.delay(0.25, function()
		if now ~= b then return end
		local q = b.inputs[1]
		q.moveX, q.moveZ, q.faceX, q.faceZ = 0, 0, face.X, face.Z
		if m.ultimate then q.ult = true else q.skill = 1 end
		if m.defend then -- somebody has to attack for it to show
			task.wait(m.startup + 0.1)
			local foe = b.inputs[which + 1]
			foe.faceX, foe.faceZ, foe.strike = -face.X, -face.Z, true
		end
	end)
end

function Trial.close()
	local b = now
	if not b then return end
	now = nil
	if b.teach then
		Hud.close()
		Director.reach = FAR
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end
	if holding then holding = nil; draw() end
	Show.close()
	for c in table.clone(b.walls) do wallAt(b, c, false) end
	Push.detach(b.body)
	for _, d in b.dummies do Push.detach(d.model) end
	local hum = b.body:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed, hum.AutoRotate = 22, true end
end
function Trial.on(): boolean return now ~= nil end
-- The first dummy, for a bot that plays the guide.
function Trial.foe(): BasePart? return if now then rootOf(now.dummies[1].model) else nil end
return Trial
