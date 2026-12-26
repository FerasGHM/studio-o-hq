--!strict
-- Hit effects, element bursts, camera kick and sound.
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Forms = require(script.Parent.Forms)
local Grand = require(script.Parent.Grand)
local Quality = require(script.Parent.Quality)
local Anim = require(script.Parent.Anim)
local Palette = require(script.Parent.Palette)
local Director = require(script.Parent.Director)
local Tempo = require(script.Parent.Tempo)
local Fx = {}
local PLAIN = { Fire = Color3.fromRGB(255, 116, 44), Water = Color3.fromRGB(64, 172, 255), Earth = Color3.fromRGB(176, 150, 92), Air = Color3.fromRGB(222, 244, 255) }
Fx.COLOR = Palette.table(function(look, element) return if look == Palette.Base[element] then (PLAIN :: any)[element] else look.ink[3] end)

local folder = Instance.new("Folder")
folder.Name = "Fx"
folder.Parent = workspace

local function spot(at: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	a.Parent = workspace.Terrain
	Debris:AddItem(a, 2)
	return a
end

local shots: { [number]: { part: BasePart, dir: Vector3, speed: number, element: string, sun: Grand.Sun?, rock: Forms.Rock?, at: Vector3, wind: Vector3? } } = {}
function Fx.shot(id: number, at: Vector3, dir: Vector3, speed: number, element: string, wind: Vector3?)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Color = (Fx.COLOR :: any)[element]
	if element == "Earth" then
		p.Material, p.Size = Enum.Material.Slate, Vector3.new(3, 2.6, 3.4)
	elseif element == "Air" then
		p.Material, p.Size, p.Transparency = Enum.Material.Neon, Vector3.new(7, 0.3, 1.2), 0.3
	else
		p.Material, p.Shape, p.Size = Enum.Material.Neon, Enum.PartType.Ball, Vector3.new(2.6, 2.6, 2.6)
	end
	p.CFrame = CFrame.lookAt(at, at + dir)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(-1.2, 0, 0), Vector3.new(1.2, 0, 0)
	a0.Parent, a1.Parent = p, p
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1, t.Lifetime = a0, a1, 0.25
	t.Color, t.LightEmission = ColorSequence.new(p.Color), if element == "Earth" then 0 else 0.8
	t.Transparency, t.WidthScale = NumberSequence.new(0.2, 1), NumberSequence.new(1, 0)
	t.Parent = p
	p.Parent = folder
	local sun = nil
	if element == "Fire" then -- a small sun, not a ball
		p.Transparency = 1
		sun = Grand.sun("Fire", 1.9)
		task.delay(3, sun.stop)
	end
	local rock = nil
	if element == "Earth" then
		p.Transparency = 1
		rock = Forms.rock(3.6)
		task.delay(3, rock.stop)
	elseif element == "Water" then -- a lance of ice
		p.Shape, p.Material, p.Size, p.Color, p.Transparency = Enum.PartType.Block, Enum.Material.Ice, Vector3.new(0.7, 0.7, 8), Color3.fromRGB(176, 230, 255), 0.1
		local theme = Palette.theme()
		if theme then p.Color = theme.ink[2] end
	end
	shots[id] = { rock = rock, part = p, dir = dir, speed = speed, element = element, sun = sun, at = at, wind = wind }
	Debris:AddItem(p, 3)
end
-- Deflect sent it back.
function Fx.turnShot(id: number, dir: Vector3) if shots[id] then shots[id].dir = dir end end
-- Returns the shot's element so the caller can draw the burst.
function Fx.endShot(id: number): string?
	local s = shots[id]
	if not s then return nil end
	shots[id] = nil
	if s.sun then s.sun.stop() end
	if s.rock then s.rock.burst() end
	s.part:Destroy()
	return s.element
end

local LIMBS = { "RightHand", "LeftHand", "RightFoot", "LeftFoot" }
function Fx.trails(model: Model, element: string, time: number)
	if Anim.acting(model) then return end -- acts bring their own wind; ribbons on limbs this fast only break up
	for _, n in LIMBS do
		local limb = model:FindFirstChild(n) :: BasePart?
		if limb then
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = Vector3.new(0, 0.35, 0), Vector3.new(0, -0.35, 0)
			a0.Parent, a1.Parent = limb, limb
			local t = Instance.new("Trail")
			t.Attachment0, t.Attachment1, t.Lifetime, t.MinLength = a0, a1, 0.18, 0.05
			t.Color, t.LightEmission = ColorSequence.new((Fx.COLOR :: any)[element]), 0.7
			t.Transparency, t.WidthScale = NumberSequence.new(0.25, 1), NumberSequence.new(1, 0.2)
			t.Parent = limb
			task.delay(time, function() t.Enabled = false end)
			for _, x in { a0, a1, t } :: { Instance } do Debris:AddItem(x, time + 0.3) end
		end
	end
end

-- Each fighter's own two small lights: a brief tint when flashed, and a steady rim in dark scenes.
-- (A Highlight looks similar but costs 11 ms a frame at 1080p, more than the whole arena.)
type Rim = { color: Color3, lights: { PointLight }, base: number }
local rims: { [Model]: Rim } = {}
local REST = TweenInfo.new(0.3)
local function rest(r: Rim, over: TweenInfo)
	for _, l in r.lights do TweenService:Create(l, over, { Brightness = r.base, Color = r.color }):Play() end
end
function Fx.outline(model: Model, color: Color3)
	Fx.unline(model)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local r: Rim = { color = color, lights = {}, base = 0 }
	for _, z in { -3.2, 3.2 } do
		local a = Instance.new("Attachment")
		a.Name, a.Position = "Rim", Vector3.new(0, 2.6, z)
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = color, 0, 7, false
		l.Parent, a.Parent = a, root
		table.insert(r.lights, l)
	end
	rims[model] = r
end
function Fx.unline(model: Model)
	local r = rims[model]
	rims[model] = nil
	if r then for _, l in r.lights do if l.Parent then l.Parent:Destroy() end end end
end
function Fx.flash(model: Model, color: Color3, time: number, strong: number?)
	local r = rims[model]
	if not r then return end
	for _, l in r.lights do l.Color, l.Brightness = color, strong or 1.4 end
	rest(r, TweenInfo.new(math.max(time, 0.12)))
end
-- Keeps the fighters readable while an ultimate darkens the arena.
function Fx.rim(on: boolean)
	for _, r in rims do r.base = if on then 0.3 else 0; rest(r, REST) end
end

function Fx.number(at: Vector3, text: string, color: Color3, big: boolean)
	local a = spot(at + Vector3.new(math.random() * 3 - 1.5, 2, math.random() * 3 - 1.5))
	local g = Instance.new("BillboardGui")
	g.Size, g.AlwaysOnTop, g.LightInfluence = UDim2.fromOffset(120, 40), true, 0
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Size, l.Text, l.TextColor3 = 1, UDim2.fromScale(1, 1), text, color
	l.Font, l.TextSize, l.TextStrokeTransparency = Enum.Font.GothamBlack, if big then 30 else 21, 0.4
	l.Parent = g
	g.Parent = a
	TweenService:Create(g, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, 3, 0) }):Play()
	TweenService:Create(l, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(g, 0.7)
end

-- Camera: a decaying kick added on top of whatever the camera is doing.
local kick, punch = 0, 0
function Fx.kick(amount: number) if Tempo.quiet() then return end if Quality.calm then amount *= 0.2 end kick = math.min(1.6, kick + amount) end
function Fx.punch(amount: number) if Quality.calm or Tempo.quiet() then return end punch = math.min(14, punch + amount) end
RunService:BindToRenderStep("FxCamera", Enum.RenderPriority.Camera.Value + 5, function(dt)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local t = os.clock() * 34
	if kick > 0.01 then
		cam.CFrame *= CFrame.new(math.noise(t, 1) * kick, math.noise(t, 7) * kick, 0) * CFrame.Angles(0, 0, math.rad(math.noise(t, 13) * kick * 2.5))
	end
	kick *= math.exp(-dt * 9)
	punch *= math.exp(-dt * 8)
	cam.FieldOfView = math.clamp(61 - punch + Director.fov, 35, 86)
	for _, s in shots do
		if s.wind then s.dir = (s.dir + s.wind * dt * Tempo.rate / s.speed).Unit end
		if s.part.Parent then s.part.CFrame += s.dir * s.speed * dt * Tempo.rate end
		if s.sun then s.sun.set(s.part.Position, 1) end
		if s.rock then s.rock.set(s.part.CFrame * CFrame.Angles(-os.clock() * 14, 0, 0.3)) end
	end
end)

return Fx
