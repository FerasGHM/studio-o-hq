--!strict
-- Trying a look on: a small stage high above the lobby, where a copy of the player's own body wears it.
-- On this device only; nothing here is saved or sent.
--   Tryon.open(items, at, act, done)    items: the shop's cards; `act(item)` gives the main button: its words, what it does
--   Tryon.close()                       also when a battle begins
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Text = require(Shared.api.Text)
local Rules = require(Shared.content.Market)
local Moves = require(Shared.rules.Moves)
local Client = script.Parent.Parent
local Ui = require(Client.common.Ui)
local Anim = require(Client.fx.Anim)
local Aura = require(Client.fx.Aura)
local Director = require(Client.fx.Director)
local Epic = require(Client.fx.Epic)
local Grand = require(Client.fx.Grand)
local MoveFx = require(Client.fx.MoveFx)
local Palette = require(Client.fx.Palette)
local Sfx = require(Client.fx.Sfx)
local Tempo = require(Client.fx.Tempo)
require(Client.fx.Looks) -- how each move is drawn
local Finishers = require(script.Parent.Finishers)
local Play = require(script.Parent.Play)
local Tags = require(script.Parent.Tags)
local Themes = require(script.Parent.Themes)
local Trails = require(script.Parent.Trails)
local Tryon = { WALL = 82 } -- studs from the middle of the stage to its wall
local V, C, CF, M = Vector3.new, Color3.fromRGB, CFrame.new, Enum.Material
local ORIGIN = V(0, 900, 0)
local player = Players.LocalPlayer
-- What shows a theme best: three skills that differ, and the ultimate's sounds stay for the fight.
local MOVES: { [string]: { string } } = { Fire = { "FlareBurst", "CinderKick", "CometDrive" }, Water = { "Geyser", "TideWhip", "Undertow" }, Earth = { "Pillar", "StoneShot", "Quake" }, Air = { "GustPalm", "Crescent", "Downburst" } }
type Item = Rules.Item
type Act = (Item) -> (string, (() -> ())?, string?)
type Show = { step: (number) -> (), stop: () -> (), eye: Vector3, look: Vector3, film: boolean? }
type Open = { items: { Item }, at: number, act: Act, done: () -> (), folder: Folder, show: Show?, gui: ScreenGui, held: BasePart?, was: CFrame, kind: Enum.CameraType, name: TextLabel, says: TextLabel, go: TextButton, buy: TextButton, run: (() -> ())?, hid: { [ScreenGui]: boolean } }
local now: Open? = nil

---------------------------------------------------------------- The stage
local function build(): Folder
	local f = Instance.new("Folder")
	f.Name = "Tryon"
	local function put(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?)
		local p = Instance.new("Part")
		p.Anchored, p.CanTouch, p.CastShadow, p.Shape = true, false, false, shape or Enum.PartType.Block
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color, p.Material, p.Parent = size, CF(ORIGIN) * cf, color, material, f
	end
	local flat = CFrame.Angles(0, 0, math.pi / 2)
	put(V(2, 170, 170), CF(0, -1, 0) * flat, C(92, 86, 108), M.Slate, Enum.PartType.Cylinder)
	put(V(2.04, 30, 30), CF(0, -1, 0) * flat, C(150, 140, 156), M.Marble, Enum.PartType.Cylinder)
	put(V(2.02, 31.4, 31.4), CF(0, -1, 0) * flat, C(224, 178, 92), M.Metal, Enum.PartType.Cylinder)
	-- A plain dark wall all round, so that every colour can be judged. It stands beyond the farthest place the
	-- camera (Director.reach) or a finisher goes to.
	for i = 1, 20 do
		local a = i / 20 * math.pi * 2
		put(V(26.8, 84, 1), CFrame.Angles(0, a, 0) * CF(0, 40, Tryon.WALL), C(52, 48, 72), M.SmoothPlastic)
		if i % 4 == 0 then
			put(V(2.4, 16, 2.4), CFrame.Angles(0, a, 0) * CF(0, 8, Tryon.WALL - 5), C(112, 104, 128), M.Marble)
			put(V(1.8, 1.8, 1.8), CFrame.Angles(0, a, 0) * CF(0, 17, Tryon.WALL - 5), C(255, 196, 112), M.Neon, Enum.PartType.Ball)
		end
	end
	f.Parent = workspace
	return f
end
-- A copy of the player, standing at `cf` (feet on the floor).
local function copy(cf: CFrame, parent: Instance): Model?
	local body = player.Character
	local root = body and body:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = body and body:FindFirstChildOfClass("Humanoid")
	if not body or not root or not hum then return nil end
	local was = body.Archivable
	body.Archivable = true
	local m = body:Clone()
	body.Archivable = was
	for _, d in m:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("ForceField") then d:Destroy() end
	end
	local h = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	h.DisplayDistanceType, h.BreakJointsOnDeath = Enum.HumanoidDisplayDistanceType.None, false
	local r = m:FindFirstChild("HumanoidRootPart") :: BasePart
	r.Anchored = true
	m.Name = "TryonBody"
	m:PivotTo(cf * CF(0, r.Size.Y / 2 + hum.HipHeight, 0))
	m.Parent = parent
	return m
end
-- One of the body's own animations, by its name in Roblox's Animate script.
local function track(m: Model, name: string, fallback: string)
	local script_ = player.Character and player.Character:FindFirstChild("Animate")
	local own = script_ and script_:FindFirstChild(name)
	own = own and own:FindFirstChildOfClass("Animation")
	local a = Instance.new("Animation")
	a.AnimationId = if own then (own :: Animation).AnimationId else fallback
	local hum = m:FindFirstChildOfClass("Humanoid")
	local animator = hum and (hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum))
	if not animator then return end
	task.spawn(function()
		local good, t = pcall(function() return (animator :: Animator):LoadAnimation(a) end)
		if good then t.Looped = true; t:Play(0) end
	end)
end

---------------------------------------------------------------- What each kind of look does up there
local HERE = CF(ORIGIN) * CFrame.Angles(0, 0, 0)
local function every(first: number, gap: number, fn: () -> ()): (number) -> ()
	local due = first
	return function(dt) due -= dt; if due <= 0 then due = gap; fn() end end
end
local function dance(id: string, f: Folder): Show?
	local m = copy(HERE, f)
	if not m then return nil end
	track(m, "idle", "rbxassetid://507766388")
	Play.start(m, id, "Fire")
	local again = every(1.2, 1.2, function() if not Play.now(m) then Play.start(m, id, "Fire") end end)
	return { step = again, stop = function() Play.stop(m) end, eye = V(-3, 4.6, -12), look = V(0, 3.1, 0) }
end
local function run(id: string, f: Folder, vip: boolean): Show?
	local m = copy(HERE, f)
	if not m then return nil end
	track(m, "run", "rbxassetid://913376220")
	local root, t = m:FindFirstChild("HumanoidRootPart") :: BasePart, 0
	local high = root.Position.Y - ORIGIN.Y
	local trail = Trails.put(m, id)
	local off = if vip then Tags.put(m, player.DisplayName, nil, true) else nil
	return {
		step = function(dt)
			t += dt
			local a = t * 1.75
			root.CFrame = CF(ORIGIN + V(math.sin(a) * 8.5, high, math.cos(a) * 8.5)) * CFrame.Angles(0, a - math.pi / 2, 0)
			if trail then trail.step(true, dt) end
		end,
		stop = function() if trail then trail.stop() end; if off then off() end end,
		eye = V(0, 9, -20), look = V(0, 2, 0),
	}
end
local function theme(id: string, element: string, f: Folder): Show?
	local at = CF(ORIGIN + V(0, 0, 9))
	local m = copy(at, f)
	if not m then return nil end
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart
	Palette.wear(m, element, Themes.All[id])
	Anim.attach(m, element)
	Aura.attach(m, element)
	Aura.power(m, 0.5)
	local n, live = 0, true
	local next_ = every(0.4, 2.6, function()
		n = n % 3 + 1
		local move = Moves.ById[MOVES[element][n]]
		Palette.with(m, element, function()
			Anim.move(m, move.id, false, move.startup, move.active, move.recovery)
			Epic.gather(root, element, move.startup, false)
			Aura.surge(m, move.startup + move.active)
			Tempo.after(move.startup, function()
				if not live then return end
				local cf = CFrame.lookAt(root.Position, root.Position - Vector3.zAxis)
				if not Epic.contact(move.id, false, { cf = cf, foot = CF(ORIGIN.X, ORIGIN.Y + 0.1, root.Position.Z) * cf.Rotation, model = m, root = root, element = element }) then MoveFx.contact(move.id, false, root) end
				Grand.motes(cf * CF(0, 0.5, -3), element, 14, 20, 60, 1.1)
				Sfx.play(element .. "Swing", root.Position)
				Sfx.play(move.id, root.Position)
			end)
		end)
	end)
	return { step = next_, stop = function() live = false; Anim.detach(m); Aura.detach(m) end, eye = V(24, 9, 5), look = V(0, 3.4, -2) }
end
local function finisher(id: string, f: Folder): Show?
	local m, foe = copy(CF(ORIGIN + V(0, 0, 3)), f), copy(CF(ORIGIN + V(0, 0, -2.4)) * CFrame.Angles(0, math.pi, 0), f)
	if not m or not foe then return nil end
	for _, d in foe:GetDescendants() do if d:IsA("Clothing") or d:IsA("Accessory") then d:Destroy() elseif d:IsA("BasePart") and d.Transparency < 1 then d.Color = C(206, 176, 140) end end
	Anim.attach(m, "Fire")
	Anim.attach(foe, "Earth")
	local live = true
	local again = every(0.8, 5.6, function()
		Finishers.free()
		Anim.stop(m)
		local s = Moves.Strikes.Fire[4]
		Anim.move(m, s.id, false, s.startup, s.active, s.recovery)
		Tempo.after(s.startup, function()
			if not live then return end
			Sfx.play("slam", foe:GetPivot().Position)
			Finishers.play(id, m, foe, ORIGIN.Y)
		end)
		Tempo.after(2.4, function() if live then Anim.play(m, "win", 0.5, 0.4, 1, true) end end)
	end)
	return { step = again, stop = function() live = false; Finishers.free(); Director.stop(); Tempo.reset(); Anim.detach(m); Anim.detach(foe) end, eye = V(16, 5, 0), look = V(0, 3.4, 0), film = true }
end
local function begin(i: Item, f: Folder): Show?
	if i.id == "vip" then return run("GoldKoi", f, true) end
	local l = i.look
	if not l then return nil end
	local kind, element = string.match(l.place, "^(%w+):?(%w*)$")
	if kind == "theme" then return theme(l.id, element :: string, f)
	elseif kind == "finisher" then return finisher(l.id, f)
	elseif kind == "trail" then return run(l.id, f, false) end
	return dance(l.id, f)
end
function Tryon.can(i: Item): boolean return i.id == "vip" or i.look ~= nil and i.look.ready end

---------------------------------------------------------------- Opening, going on, closing
local say = function(key: string, args: any?): string return Text.get("shop." .. key, args) end
local function words(o: Open)
	local i = o.items[o.at]
	o.name.Text = i.name
	o.says.Text = if i.look then say((string.match(i.look.place, "^%w+") :: string) .. "Says", { element = string.match(i.look.place, ":(%w+)$") }) else say("vipTry")
	local text, fn, price = o.act(i)
	o.go.Text, o.run = text, fn
	o.go.AutoButtonColor, o.go.BackgroundTransparency = fn ~= nil, if fn then 0 else 0.5
	-- With a price (the test version) both stand side by side, or the price alone when there is nothing to wear.
	o.buy.Text, o.buy.Visible, o.go.Visible = price or "", price ~= nil, price == nil or fn ~= nil
	o.buy.Size, o.buy.Position = UDim2.fromOffset(if fn then 244 else 500, 48), UDim2.fromOffset(if fn then 522 else 266, 72)
	o.go.Size = UDim2.fromOffset(if price then 244 else 500, 48)
end
local function wear(o: Open)
	if o.show then o.show.stop(); o.show = nil end
	for _, m in o.folder:GetChildren() do if m:IsA("Model") then m:Destroy() end end
	o.show = begin(o.items[o.at], o.folder)
	words(o)
end
-- After a purchase or a change of clothes the main button says something new.
function Tryon.refresh() if now then words(now) end end
function Tryon.now(): boolean return now ~= nil end
function Tryon.close()
	local o = now
	if not o then return end
	now = nil
	if o.show then o.show.stop() end
	o.gui:Destroy()
	o.folder:Destroy()
	for g in o.hid do g.Enabled = true end
	if o.held then o.held.Anchored = false end
	local cam = workspace.CurrentCamera
	cam.CameraType, cam.CFrame = o.kind, o.was
	o.done()
end
function Tryon.open(items: { Item }, at: number, act: Act, done: () -> ())
	Tryon.close()
	local cam = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local g = Ui.make("ScreenGui", player:WaitForChild("PlayerGui"), { Name = "Tryon", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 30 })
	local bar = Ui.make("Frame", g, { Name = "Bar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(780, 132), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.06 })
	Ui.round(bar, 18)
	Ui.scale(bar)
	local function button(name: string, text: string, tint: Color3, x: number, y: number, w: number, h: number, fn: () -> ()): TextButton
		local b = Ui.button(bar, text, tint, fn)
		b.Name, b.Position, b.Size = name, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
		return b
	end
	local o: Open
	local function turn(by: number) return function() o.at = (o.at - 1 + by) % #o.items + 1; wear(o) end end
	if #items > 1 then
		button("Before", "<", Ui.PAPER, 14, 14, 56, 46, turn(-1))
		button("Next", ">", Ui.PAPER, 710, 14, 56, 46, turn(1))
	end
	local name = Ui.text(bar, "", 24, { Name = "Look", Font = Enum.Font.GothamBlack, TextColor3 = Ui.GOLD, Position = UDim2.fromOffset(80, 10), Size = UDim2.fromOffset(620, 28), TextWrapped = false })
	local says = Ui.text(bar, "", 16, { Name = "Says", Font = Enum.Font.GothamMedium, TextColor3 = Ui.MUTE, Position = UDim2.fromOffset(80, 38), Size = UDim2.fromOffset(620, 22), TextWrapped = false })
	button("Back", say("back"), Ui.PAPER, 14, 72, 240, 48, Tryon.close)
	local go = button("Go", "", Ui.GOLD, 266, 72, 500, 48, function() if o.run then o.run() end end)
	local buy = button("Buy", "", Ui.PAPER, 522, 72, 244, 48, function() o.says.Text = say("testBuy") end)
	o = { items = items, at = at, act = act, done = done, folder = build(), show = nil, gui = g, held = root, was = cam.CFrame, kind = cam.CameraType, name = name, says = says, go = go, buy = buy, run = nil, hid = {} }
	if root then root.Anchored = true end -- the real body waits where it was
	for _, x in { "Home", "TouchGui" } do
		local other = (g.Parent :: Instance):FindFirstChild(x) :: ScreenGui?
		if other and other.Enabled then other.Enabled = false; o.hid[other] = true end
	end
	Director.reach = Tryon.WALL - 8
	now = o
	wear(o)
end
RunService.Heartbeat:Connect(function(dt) if now and now.show then now.show.step(math.min(dt, 0.1)) end end)
RunService:BindToRenderStep("Tryon", Enum.RenderPriority.Camera.Value + 4, function(dt)
	local s = now and now.show
	if not s then return end
	local cam = workspace.CurrentCamera
	-- The bar covers the bottom, so the stage is seen a little higher.
	local eye, look = ORIGIN + s.eye, ORIGIN + s.look - V(0, 0.9, 0)
	local cf = CFrame.lookAt(eye, look)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = if s.film then Director.frame(cf, { me = ORIGIN + V(0, 3, 3), foe = ORIGIN + V(0, 3, -2.4), dir = -Vector3.zAxis, side = Vector3.xAxis, gap = 5.4, origin = ORIGIN }, dt) else cf
end)
Bus.on("fight", function(what) if what == "start" then Tryon.close() end end)
return Tryon
