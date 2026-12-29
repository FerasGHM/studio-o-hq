--!strict
-- The Crossing: a round duelling ground where four lands meet. Everything here is
-- scenery, built on each player's own device; the server only holds the invisible floor.
-- Fire is the +x +z quarter, then Water, Earth and Air, turning anticlockwise.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Terrain = workspace.Terrain
local TweenService = game:GetService("TweenService")
local Sky = require(script.Parent.Sky)
local Scene = {}
local M = Enum.Material

Scene.TINT = { Color3.fromRGB(255, 112, 48), Color3.fromRGB(58, 176, 255), Color3.fromRGB(138, 198, 72), Color3.fromRGB(232, 246, 255) }
local moving: { (number) -> () } = {}

-- An arena may bring its own light: any of these by name.
export type Light = { clock: number?, bright: number?, expose: number?, ambient: Color3?, outdoor: Color3?, density: number?, haze: number?, glare: number?, air: Color3?, decay: Color3?, tint: Color3?, sat: number?, contrast: number? }
local function only(class: string): any
	local o = Lighting:FindFirstChildOfClass(class)
	if not o then o = Instance.new(class :: any); (o :: Instance).Parent = Lighting end
	return o
end
-- Only the light, so the time of day can pass while an arena stands.
local function hour(l: Light)
	Sky.forget()
	Lighting.ClockTime, Lighting.GeographicLatitude = l.clock or 13.2, 24
	Lighting.Brightness, Lighting.ExposureCompensation = l.bright or 2, l.expose or -0.08
	Lighting.Ambient, Lighting.OutdoorAmbient = l.ambient or Color3.fromRGB(112, 108, 122), l.outdoor or Color3.fromRGB(132, 134, 150)
	Lighting.ShadowSoftness = 0.8
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.6, 0.4
	local air = only("Atmosphere")
	air.Density, air.Offset, air.Haze, air.Glare = l.density or 0.3, 0.1, l.haze or 1.3, l.glare or 0.2
	air.Color, air.Decay = l.air or Color3.fromRGB(206, 224, 240), l.decay or Color3.fromRGB(150, 176, 206)
	local grade = only("ColorCorrectionEffect")
	grade.Saturation, grade.Contrast, grade.TintColor = l.sat or 0.04, l.contrast or 0.08, l.tint or Color3.fromRGB(255, 250, 242)
	local bloom = only("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.25, 18, 2
end
local function light(l: Light)
	hour(l)
	-- No Clouds object: the sky already has painted ones, and it cost 9 ms a frame at 1080p.
	for m, c in {
		[M.Grass] = Color3.fromRGB(104, 142, 72), [M.LeafyGrass] = Color3.fromRGB(78, 134, 74), [M.Sand] = Color3.fromRGB(204, 178, 128),
		[M.Limestone] = Color3.fromRGB(176, 164, 144), [M.Mud] = Color3.fromRGB(116, 82, 56), [M.Basalt] = Color3.fromRGB(62, 52, 54),
		[M.CrackedLava] = Color3.fromRGB(232, 156, 74), [M.Rock] = Color3.fromRGB(122, 118, 106), [M.Snow] = Color3.fromRGB(196, 206, 220),
		[M.Ground] = Color3.fromRGB(84, 66, 54), [M.WoodPlanks] = Color3.fromRGB(172, 126, 84), [M.Slate] = Color3.fromRGB(150, 160, 178), [M.Sandstone] = Color3.fromRGB(200, 162, 116),
	} do Terrain:SetMaterialColor(m, c) end
	Terrain.WaterColor, Terrain.WaterTransparency, Terrain.WaterReflectance = Color3.fromRGB(24, 104, 150), 0.4, 0.4
	Terrain.WaterWaveSize, Terrain.WaterWaveSpeed = 0.06, 8
end

local lamps: { [Part]: Color3 } = {}
local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Shape = shape or Enum.PartType.Block
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material
	p.CastShadow = false
	p.Parent = parent
	if material == Enum.Material.Neon then lamps[p] = color end
	return p
end
local function smoke(parent: Instance, texture: string, a: Color3, b: Color3, size: number, rate: number, life: number, rise: number, glow: number, clear: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color = "rbxasset://textures/particles/" .. texture, ColorSequence.new(a, b)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.5), NumberSequenceKeypoint.new(1, size) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, clear), NumberSequenceKeypoint.new(1, 1) })
	e.Rate, e.Lifetime, e.Speed, e.LightEmission = rate, NumberRange.new(life * 0.7, life), NumberRange.new(rise * 0.7, rise), glow
	e.SpreadAngle, e.Rotation = Vector2.new(10, 10), NumberRange.new(0, 360)
	e.EmissionDirection, e.Parent = Enum.NormalId.Top, parent
	return e
end

local STONE, GOLD = Color3.fromRGB(196, 184, 162), Color3.fromRGB(212, 160, 74)

-- Which land a direction belongs to, 1 to 4, with a wandering border.
local function land(x: number, z: number): number
	local a = math.atan2(z, x) + math.noise(x * 0.02, z * 0.02, 5) * 0.5
	return math.floor(a / (math.pi / 2)) % 4 + 1
end
local function smooth(a: number, b: number, x: number): number
	local k = math.clamp((x - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end
local function height(x: number, z: number, which: number): number
	local r = math.sqrt(x * x + z * z)
	local hills = 6 + 13 * (0.5 + math.noise(x * 0.022, z * 0.022, 1.7)) + (if which == 4 then 6 else 0) - (if which == 2 then 9 else 0)
	local far = 34 + 44 * math.abs(math.noise(x * 0.013, z * 0.013, 8.2))
	local h = smooth(74, 112, r) * hills + smooth(128, 196, r) * far
	if which == 2 then h -= smooth(72, 86, r) * (1 - smooth(120, 160, r)) * 5 end -- a lagoon
	return h
end

local SIDE, DEPTH = 120, 28 -- voxels: 480 studs across
local function hills(origin: Vector3)
	local lo = origin - Vector3.new(SIDE * 2, 16, SIDE * 2)
	-- In strips, so a phone never stalls on one huge write.
	local STRIP = 12
	for x0 = 1, SIDE, STRIP do
		local mats, occ = table.create(STRIP), table.create(STRIP)
		for i = 1, STRIP do
			mats[i], occ[i] = table.create(DEPTH), table.create(DEPTH)
			for y = 1, DEPTH do mats[i][y], occ[i][y] = table.create(SIDE, M.Air), table.create(SIDE, 0) end
			for zi = 1, SIDE do
				local x, z = (x0 + i - 2) * 4 + 2 - SIDE * 2, (zi - 1) * 4 + 2 - SIDE * 2
				local r = math.sqrt(x * x + z * z)
				if r < 60 or r > 236 then continue end
				local which = land(x, z)
				local h = height(x, z, which)
				local n = math.noise(x * 0.05, z * 0.05, 3)
				local top: Enum.Material
				if which == 1 then top = if math.abs(math.noise(x * 0.03, z * 0.03, 20)) < 0.045 and r > 72 then M.CrackedLava else M.Basalt
				elseif which == 2 then top = if h < 3 then M.Sand else M.LeafyGrass
				elseif which == 3 then top = if n > 0.22 or h > 34 then M.Rock else M.Grass
				else top = if h > 13 + n * 8 then M.Snow else M.Slate end
				if r < 72 then top = if n > 0.1 then top else M.Grass end
				for y = 1, DEPTH do
					local cell = (y - 1) * 4 - 16 -- bottom of this voxel
					local fill = math.clamp((h - 2 - cell) / 4, 0, 1) -- see Ground.paint for the 2
					if fill > 0.02 then
						mats[i][y][zi], occ[i][y][zi] = top, fill
					elseif which == 2 and r > 70 and cell < -1 then
						mats[i][y][zi], occ[i][y][zi] = M.Water, if cell >= -4 then 0.7 else 1
					end
				end
			end
		end
		local a = lo + Vector3.new((x0 - 1) * 4, 0, 0)
		Terrain:WriteVoxels(Region3.new(a, a + Vector3.new(STRIP * 4, DEPTH * 4, SIDE * 4)), 4, mats, occ)
	end
end

-- A gateway on each side, seen over the opponent's shoulder from anywhere.
local function gate(f: Instance, origin: Vector3, i: number)
	local a = (i - 0.5) * math.pi / 2
	local tint = Scene.TINT[i]
	local cf = CFrame.lookAt(origin + Vector3.new(math.cos(a), 0, math.sin(a)) * 78, origin)
	local body = if i == 1 then Color3.fromRGB(92, 66, 66) elseif i == 3 then Color3.fromRGB(168, 152, 122) else STONE
	for s = -1, 1, 2 do
		part(f, Vector3.new(6, 3, 6), cf * CFrame.new(s * 10, 1.5, 0), STONE, M.Limestone)
		part(f, Vector3.new(3.6, 18, 3.6), cf * CFrame.new(s * 10, 11, 0) * CFrame.Angles(0, 0, s * 0.05), body, M.SmoothPlastic)
		part(f, Vector3.new(4.6, 1.2, 4.6), cf * CFrame.new(s * 9.6, 19, 0), GOLD, M.Metal)
		part(f, Vector3.new(0.5, 11, 0.4), cf * CFrame.new(s * 10, 10, -2), tint, M.Neon)
	end
	part(f, Vector3.new(30, 2.2, 4.4), cf * CFrame.new(0, 21, 0), body, M.SmoothPlastic)
	part(f, Vector3.new(23, 1.4, 3.6), cf * CFrame.new(0, 17.2, 0), body, M.SmoothPlastic)
	for s = -1, 1, 2 do part(f, Vector3.new(6, 1.6, 4.4), cf * CFrame.new(s * 16.6, 22.2, 0) * CFrame.Angles(0, 0, s * 0.4), GOLD, M.Metal) end
	local gem = part(f, Vector3.new(3.4, 3.4, 3.4), cf * CFrame.new(0, 26, 0), tint, M.Neon)
	table.insert(moving, function(t) gem.CFrame = cf * CFrame.new(0, 26 + math.sin(t * 1.4 + i) * 0.6, 0) * CFrame.Angles(math.pi / 4, t * 0.8, math.pi / 4) end)
	-- Long banner below the lintel.
	for s = -1, 1, 2 do
		local cloth = part(f, Vector3.new(2.6, 9, 0.2), cf * CFrame.new(s * 5.4, 12, -1.6), tint:Lerp(Color3.new(1, 1, 1), 0.1), M.SmoothPlastic)
		table.insert(moving, function(t) cloth.CFrame = cf * CFrame.new(s * 5.4, 16.4, -1.6) * CFrame.Angles(math.sin(t * 1.7 + s + i) * 0.12, 0, 0) * CFrame.new(0, -4.5, 0) end)
	end
end

local function around(i: number, spread: number, r: number, origin: Vector3): Vector3
	local a = (i - 0.5) * math.pi / 2 + spread
	return origin + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
end
local function ground(at: Vector3, origin: Vector3): Vector3
	local d = at - origin
	return Vector3.new(at.X, origin.Y + math.max(0, height(d.X, d.Z, land(d.X, d.Z))), at.Z)
end

-- A flame goes out while the camera stands in it: the picture would be nothing but yellow.
local function torch(flame: Fire, at: Vector3)
	table.insert(moving, function() flame.Enabled = (workspace.CurrentCamera.CFrame.Position - at).Magnitude > flame.Size * 2 end)
end
local function fire(f: Instance, origin: Vector3, rng: Random)
	for _, s in { -0.6, -0.3, 0.3, 0.6 } do
		local at = around(1, s, 68, origin)
		part(f, Vector3.new(1.6, 4, 1.6), CFrame.new(at + Vector3.new(0, 2, 0)), Color3.fromRGB(70, 56, 58), M.SmoothPlastic)
		part(f, Vector3.new(1.2, 4.6, 4.6), CFrame.new(at + Vector3.new(0, 4.4, 0)) * CFrame.Angles(0, 0, math.pi / 2), GOLD, M.Metal, Enum.PartType.Cylinder)
		local coal = part(f, Vector3.new(0.4, 3.6, 3.6), CFrame.new(at + Vector3.new(0, 5, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(255, 150, 50), M.Neon, Enum.PartType.Cylinder)
		local a = Instance.new("Attachment")
		a.Parent = coal
		a.WorldCFrame = CFrame.new(at + Vector3.new(0, 5, 0))
		local flame = Instance.new("Fire")
		flame.Size, flame.Heat, flame.Color, flame.SecondaryColor = 6, 10, Color3.fromRGB(255, 160, 60), Color3.fromRGB(220, 50, 20)
		flame.Parent = a
		torch(flame, at + Vector3.new(0, 5, 0))
	end
	-- Broken columns of basalt.
	for _ = 1, 26 do
		local at = ground(around(1, rng:NextNumber(-0.72, 0.72), rng:NextNumber(82, 128), origin), origin)
		local h = rng:NextNumber(4, 15)
		part(f, Vector3.new(rng:NextNumber(2.4, 5), h, rng:NextNumber(2.4, 5)), CFrame.new(at + Vector3.new(0, h * 0.35, 0)) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 3), rng:NextNumber(-0.2, 0.2)), Color3.fromRGB(78, 62, 66), M.Basalt)
	end
	-- The volcano.
	local peak = around(1, 0, 196, origin)
	for k = 0, 9 do
		Terrain:FillCylinder(CFrame.new(peak + Vector3.new(0, 18 + k * 9, 0)), 10, 50 - k * 4.2, M.Basalt)
	end
	Terrain:FillCylinder(CFrame.new(peak + Vector3.new(0, 104, 0)), 8, 9, M.CrackedLava)
	-- Lava runs down the flank, following the cone.
	for _, s in { -0.7, 0, 0.8 } do
		for k = 0, 24 do
			local y = 102 - k * 3.6
			local r = 50 - (y - 18) / 9 * 4.2 + 1.5
			local face = CFrame.lookAt(peak, Vector3.new(origin.X, peak.Y, origin.Z)) * CFrame.Angles(0, s + math.sin(k * 0.6 + s) * 0.12, 0)
			Terrain:FillBall((face * CFrame.new(0, y, -r)).Position, 2.6 + k * 0.06, M.CrackedLava)
		end
	end
	local top = part(f, Vector3.one, CFrame.new(peak + Vector3.new(0, 108, 0)), Color3.new(), M.SmoothPlastic)
	top.Transparency = 1
	smoke(top, "smoke_main.dds", Color3.fromRGB(255, 176, 120), Color3.fromRGB(120, 108, 116), 46, 1.6, 12, 9, 0, 0.35)
end

local function water(f: Instance, origin: Vector3, rng: Random)
	-- Three falls dropping from a cliff into the lagoon.
	for n, s in { -0.34, 0, 0.36 } do
		local at = around(2, s, 122 + n % 2 * 6, origin)
		local cf = CFrame.lookAt(at, origin)
		local h, w = 44 + n % 2 * 12, 11 + n * 2
		Terrain:FillBlock(cf * CFrame.new(0, h / 2 - 2, 9), Vector3.new(w + 26, h, 16), M.Rock)
		Terrain:FillBlock(cf * CFrame.new(0, h - 1, 9), Vector3.new(w + 26, 5, 18), M.LeafyGrass)
		-- A sheet of water with two bands of foam running down in front of it.
		local sheet = part(f, Vector3.new(w, h, 1), cf * CFrame.new(0, h / 2, -1.6), Color3.fromRGB(104, 184, 216), M.SmoothPlastic)
		sheet.Transparency = 0.12
		local host = part(f, Vector3.one, cf, Color3.new(), M.SmoothPlastic)
		host.Transparency = 1
		for k = 1, 2 do
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Position, b.Position = Vector3.new((k - 1.5) * w * 0.4, h, -2.6 - k * 0.3), Vector3.new((k - 1.5) * w * 0.4, 0, -2.8 - k * 0.3)
			a.Parent, b.Parent = host, host
			local foam = Instance.new("Beam")
			foam.Attachment0, foam.Attachment1, foam.FaceCamera = a, b, true
			foam.Texture, foam.TextureMode = "rbxasset://textures/particles/smoke_main.dds", Enum.TextureMode.Wrap
			foam.TextureLength, foam.TextureSpeed = 9 + k * 4, 1.1 + k * 0.4
			foam.Width0, foam.Width1, foam.Color = w * 0.7, w * 0.8, ColorSequence.new(Color3.new(1, 1, 1))
			foam.Transparency, foam.LightInfluence = NumberSequence.new(0.1), 0.6
			foam.Parent = host
		end
		local crest = part(f, Vector3.new(w, 1, 1), cf * CFrame.new(0, h, -2.4), Color3.new(), M.SmoothPlastic)
		crest.Transparency = 1
		local drops = smoke(crest, "smoke_main.dds", Color3.new(1, 1, 1), Color3.fromRGB(190, 226, 244), 5, 14, 1.5, 3, 0, 0.25)
		drops.EmissionDirection, drops.Acceleration = Enum.NormalId.Bottom, Vector3.new(0, -34, 0)
		local spray = part(f, Vector3.new(w, 1, 2), cf * CFrame.new(0, 0, -5), Color3.new(), M.SmoothPlastic)
		spray.Transparency = 1
		smoke(spray, "smoke_main.dds", Color3.new(1, 1, 1), Color3.fromRGB(214, 240, 255), 13, 4, 2.4, 6, 0.2, 0.5)
	end
	-- Lily pads.
	for _ = 1, 18 do
		local at = around(2, rng:NextNumber(-0.6, 0.6), rng:NextNumber(82, 112), origin) + Vector3.new(0, -0.7, 0)
		local r = rng:NextNumber(2.4, 5)
		part(f, Vector3.new(0.3, r, r), CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(86, 160, 88), M.SmoothPlastic, Enum.PartType.Cylinder)
		if rng:NextNumber() < 0.4 then part(f, Vector3.new(1.1, 1.1, 1.1), CFrame.new(at + Vector3.new(0, 0.5, 0)), Color3.fromRGB(255, 176, 206), M.SmoothPlastic, Enum.PartType.Ball) end
	end
end

local function tree(f: Instance, at: Vector3, h: number, rng: Random, leaf: Color3)
	part(f, Vector3.new(h * 0.13, h, h * 0.13), CFrame.new(at + Vector3.new(0, h / 2 - 1, 0)) * CFrame.Angles(rng:NextNumber(-0.08, 0.08), 0, rng:NextNumber(-0.08, 0.08)), Color3.fromRGB(116, 82, 58), M.Wood)
	for k = 1, 6 do
		local r = h * rng:NextNumber(0.42, 0.6)
		local a = k * 1.26 + rng:NextNumber()
		local off = if k == 6 then Vector3.new(0, h * 0.28, 0) else Vector3.new(math.cos(a), rng:NextNumber(-0.15, 0.2), math.sin(a)) * h * 0.27
		part(f, Vector3.new(r, r * 0.8, r), CFrame.new(at + Vector3.new(0, h, 0) + off), leaf:Lerp(Color3.new(1, 1, 0.6), rng:NextNumber(0, 0.18)), M.Grass, Enum.PartType.Ball)
	end
end
local function earth(f: Instance, origin: Vector3, rng: Random)
	for _ = 1, 26 do
		local at = ground(around(3, rng:NextNumber(-0.74, 0.74), rng:NextNumber(86, 136), origin), origin)
		tree(f, at, rng:NextNumber(11, 21), rng, if rng:NextNumber() < 0.25 then Color3.fromRGB(206, 160, 62) else Color3.fromRGB(88, 150, 64))
	end
	for _ = 1, 16 do
		local at = ground(around(3, rng:NextNumber(-0.7, 0.7), rng:NextNumber(68, 84), origin), origin)
		local s = rng:NextNumber(2, 6)
		part(f, Vector3.new(s, s * 0.8, s * 1.1), CFrame.new(at) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0), Color3.fromRGB(150, 138, 118), M.Rock)
	end
	-- Table mountains.
	for n, s in { -0.5, -0.05, 0.45 } do
		local at = around(3, s, 200, origin)
		for k = 0, 3 do Terrain:FillCylinder(CFrame.new(at + Vector3.new(0, 12 + k * 20, 0)), 21, 32 - k * 2 - n, if k % 2 == 0 then M.Rock else M.Ground) end
		Terrain:FillCylinder(CFrame.new(at + Vector3.new(0, 84, 0)), 5, 30 - n, M.Grass)
	end
end

local function air(f: Instance, origin: Vector3, rng: Random)
	-- Wind towers with turning sails.
	for n, s in { -0.5, 0.05, 0.52 } do
		local at = ground(around(4, s, 112 + n * 5, origin), origin)
		local h = 26 + n * 5
		local cf = CFrame.lookAt(at, Vector3.new(origin.X, at.Y, origin.Z))
		part(f, Vector3.new(5, h, 5), cf * CFrame.new(0, h / 2, 0), Color3.fromRGB(238, 240, 246), M.SmoothPlastic)
		part(f, Vector3.new(6.4, 1.4, 6.4), cf * CFrame.new(0, h, 0), GOLD, M.Metal)
		local cap = Instance.new("SpecialMesh")
		cap.MeshType, cap.Scale = Enum.MeshType.Sphere, Vector3.one
		cap.Parent = part(f, Vector3.new(6, 6, 6), cf * CFrame.new(0, h + 1, 0), Color3.fromRGB(112, 170, 196), M.SmoothPlastic)
		for k = 0, 3 do
			local sail = part(f, Vector3.new(3, 13, 0.3), cf, Color3.fromRGB(250, 252, 255), M.SmoothPlastic)
			table.insert(moving, function(t) sail.CFrame = cf * CFrame.new(0, h - 2, -3.4) * CFrame.Angles(0, 0, t * 0.7 + k * math.pi / 2 + n) * CFrame.new(0, 7.5, 0) end)
		end
	end
	-- Floating islands.
	for n = 1, 6 do
		local at = around(4, rng:NextNumber(-0.7, 0.7), rng:NextNumber(125, 190), origin) + Vector3.new(0, 42 + n * 7, 0)
		local r = rng:NextNumber(8, 17)
		for k = 0, 3 do Terrain:FillCylinder(CFrame.new(at - Vector3.new(0, k * 5, 0)), 6, r * (1 - k * 0.24), if k == 0 then M.Grass else M.Slate) end
		tree(f, at + Vector3.new(0, 3, 0), 9, rng, Color3.fromRGB(240, 180, 204))
	end
	for n = 1, 12 do
		local at = ground(around(4, rng:NextNumber(-0.7, 0.7), rng:NextNumber(68, 88), origin), origin)
		local pole = CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
		part(f, Vector3.new(0.4, 11, 0.4), pole * CFrame.new(0, 5.5, 0), GOLD, M.Metal)
		local flag = part(f, Vector3.new(0.15, 6, 2.4), pole, if n % 2 == 0 then Color3.new(1, 1, 1) else Color3.fromRGB(128, 200, 222), M.SmoothPlastic)
		table.insert(moving, function(t) flag.CFrame = pole * CFrame.new(0, 7.6, 1.4) * CFrame.Angles(0, math.sin(t * 3 + n) * 0.3, 0) end)
	end
end

-- Where the waterfalls are heard from.
function Scene.falls(origin: Vector3): Vector3 return around(2, 0, 108, origin) + Vector3.new(0, 8, 0) end
-- During an ultimate every lamp in the arena sinks to a dark ember of its colour; nil relights them.
function Scene.lamps(tint: Color3?, time: number)
	for p, own in lamps do
		if p.Parent then TweenService:Create(p, TweenInfo.new(time), { Color = if tint then tint:Lerp(Color3.new(), 0.72) else own }):Play() else lamps[p] = nil end
	end
end
-- What every scenery starts with: daylight, and terrain without a trace of the last arena.
function Scene.begin()
	light({})
	table.clear(moving)
	table.clear(lamps)
	Terrain:Clear()
	Terrain.CollisionGroup = "Scenery" -- fighters stand on the server's flat floor, never on terrain
end
-- For sceneries kept elsewhere (client/match/Sceneries): step(t) runs every frame while they stand.
function Scene.move(step: (number) -> ()) table.insert(moving, step) end
Scene.part, Scene.smoke, Scene.light, Scene.hour, Scene.torch = part, smoke, light, hour, torch

function Scene.build(origin: Vector3, parent: Instance)
	local rng = Random.new(12)
	local f = Instance.new("Folder")
	f.Name = "Scene"
	hills(origin)
	-- A low rim of pale stone, with a gold line facing the fight.
	for i = 1, 56 do
		local a = i / 56 * math.pi * 2
		local cf = CFrame.lookAt(origin + Vector3.new(math.cos(a), 0, math.sin(a)) * 62.5, origin)
		part(f, Vector3.new(7.4, 1.7, 2.6), cf * CFrame.new(0, 0.7, 0), STONE:Lerp(Color3.fromRGB(196, 182, 158), rng:NextNumber()), M.Limestone)
		part(f, Vector3.new(7.2, 0.25, 0.15), cf * CFrame.new(0, 1.1, -1.34), Scene.TINT[math.floor(a / (math.pi / 2)) % 4 + 1], M.Neon)
		if i % 7 == 0 then part(f, Vector3.new(3, 3.6, 3), cf * CFrame.new(3.6, 1.6, 0.2), STONE, M.Limestone) end
	end
	for i = 1, 4 do gate(f, origin, i) end
	fire(f, origin, rng); water(f, origin, rng); earth(f, origin, rng); air(f, origin, rng)
	f.Parent = parent
end
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	for _, step in moving do step(t) end
end)
return Scene
