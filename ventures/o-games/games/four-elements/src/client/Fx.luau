--!strict
-- Hit effects, element bursts, camera kick and sound.
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Fx = {}
Fx.COLOR = { Fire = Color3.fromRGB(255, 116, 44), Water = Color3.fromRGB(64, 172, 255), Earth = Color3.fromRGB(176, 150, 92), Air = Color3.fromRGB(222, 244, 255) }
local TEX = { Fire = "fire_main", Water = "sparkles_main", Earth = "smoke_main", Air = "smoke_main" }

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

function Fx.burst(at: Vector3, element: string, size: number, count: number)
	local a = spot(at)
	local c = (Fx.COLOR :: any)[element]
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/" .. (TEX :: any)[element] .. ".dds"
	e.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.5), c)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.5), NumberSequenceKeypoint.new(0.2, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.25, 0.6)
	e.Speed = NumberRange.new(size * 5, size * 11)
	e.Drag, e.SpreadAngle, e.Rotation, e.RotSpeed = 5, Vector2.new(180, 180), NumberRange.new(0, 360), NumberRange.new(-200, 200)
	e.LightEmission = if element == "Earth" then 0 else 0.8
	e.Enabled = false
	e.Parent = a
	e:Emit(count)
end

function Fx.ring(at: Vector3, element: string, radius: number, time: number)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Transparency = Enum.Material.Neon, (Fx.COLOR :: any)[element], 0.35
	p.Size = Vector3.new(0.25, 2, 2)
	p.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2)
	p.Parent = folder
	TweenService:Create(p, TweenInfo.new(time, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, radius * 2, radius * 2), Transparency = 1 }):Play()
	Debris:AddItem(p, time + 0.1)
end

-- Rocks thrown from the ground, for Earth and heavy landings.
function Fx.rubble(at: Vector3, radius: number, n: number)
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random()
		local s = 0.7 + math.random() * 1.7
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Material, p.Color, p.Size = Enum.Material.Slate, Color3.fromRGB(112, 100, 88), Vector3.new(s, s * 1.4, s)
		local from = at + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.35
		local to = at + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * (0.8 + math.random() * 0.4)
		p.Parent = folder
		task.spawn(function()
			local t, life, h = 0, 0.5 + math.random() * 0.3, 4 + math.random() * 6
			local rx, rz = math.random() * 12, math.random() * 12
			while t < life do
				t += RunService.RenderStepped:Wait()
				local k = t / life
				p.CFrame = CFrame.new(from:Lerp(to, k) + Vector3.new(0, h * 4 * k * (1 - k), 0)) * CFrame.Angles(rx * k, 0, rz * k)
			end
			p:Destroy()
		end)
	end
end

local shots: { [number]: { part: BasePart, dir: Vector3, speed: number } } = {}
function Fx.shot(id: number, at: Vector3, dir: Vector3, speed: number, element: string)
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
	shots[id] = { part = p, dir = dir, speed = speed }
	Debris:AddItem(p, 3)
end
function Fx.endShot(id: number, at: Vector3, hit: boolean)
	local s = shots[id]
	if not s then return end
	shots[id] = nil
	s.part:Destroy()
end

local LIMBS = { "RightHand", "LeftHand", "RightFoot", "LeftFoot" }
function Fx.trails(model: Model, element: string, time: number)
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

function Fx.flash(model: Model, color: Color3, time: number)
	local h = Instance.new("Highlight")
	h.FillColor, h.FillTransparency, h.OutlineTransparency, h.DepthMode = color, 0.25, 1, Enum.HighlightDepthMode.Occluded
	h.Parent = model
	TweenService:Create(h, TweenInfo.new(time), { FillTransparency = 1 }):Play()
	Debris:AddItem(h, time)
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
function Fx.kick(amount: number) kick = math.min(1.6, kick + amount) end
function Fx.punch(amount: number) punch = math.min(14, punch + amount) end
RunService:BindToRenderStep("FxCamera", Enum.RenderPriority.Camera.Value + 5, function(dt)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local t = os.clock() * 34
	if kick > 0.01 then
		cam.CFrame *= CFrame.new(math.noise(t, 1) * kick, math.noise(t, 7) * kick, 0) * CFrame.Angles(0, 0, math.rad(math.noise(t, 13) * kick * 2.5))
	end
	kick *= math.exp(-dt * 9)
	punch *= math.exp(-dt * 8)
	cam.FieldOfView = 70 - punch
	for _, s in shots do
		if s.part.Parent then s.part.CFrame += s.dir * s.speed * dt end
	end
end)

-- Placeholder sounds that ship with Roblox. To be replaced in Studio with chosen
-- Creator Store effects, matched for loudness.
local SOUND = {
	swing = { "rbxasset://sounds/swordslash.wav", 0.35 }, heavy = { "rbxasset://sounds/swordlunge.wav", 0.5 },
	hit = { "rbxasset://sounds/snap.mp3", 0.6 }, water = { "rbxasset://sounds/impact_water.mp3", 0.5 }, swap = { "rbxasset://sounds/unsheath.wav", 0.4 },
	ping = { "rbxasset://sounds/electronicpingshort.wav", 0.5 },
}
function Fx.sound(name: string, at: Vector3?, pitch: number?)
	local def = (SOUND :: any)[name]
	if not def then return end
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed = def[1], def[2], (pitch or 1) * (0.93 + math.random() * 0.14)
	s.RollOffMaxDistance = 140
	s.Parent = if at then spot(at) else game:GetService("SoundService")
	s:Play()
	Debris:AddItem(s, 2)
end
return Fx
