--!strict
-- Builds the arena geometry once per match slot. The ground itself is flat and
-- solid; the client draws the reactive layer on top of it.
local Map = require(game:GetService("ReplicatedStorage").Shared.Map)
local World = {}
World.SPACING = 420

local function part(parent: Instance, props: { [string]: any }): BasePart
	local p: any = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do p[k] = v end
	p.Parent = parent
	return p
end

function World.build(slot: number): (Model, Vector3)
	local origin = Vector3.new((slot - 1) * World.SPACING, 0, 0)
	local m = Instance.new("Model")
	m.Name = "Arena" .. slot
	local span = Map.SIZE * 4
	part(m, { Name = "Ground", Size = Vector3.new(span, 6, span), Position = origin - Vector3.new(0, 3, 0), Color = Color3.fromRGB(96, 92, 104), Material = Enum.Material.Slate })
	-- Invisible walls keep fighters in; the ring of rock hides them.
	for i = 0, 3 do
		local a = i * math.pi / 2
		part(m, { Name = "Bound", Size = Vector3.new(span, 90, 2), CFrame = CFrame.new(origin) * CFrame.Angles(0, a, 0) * CFrame.new(0, 45, -span / 2), Transparency = 1 })
	end
	local rng = Random.new(slot * 71)
	for i = 1, 44 do
		local a = i / 44 * math.pi * 2
		local r = span * 0.62 + rng:NextNumber(-3, 9)
		local h = rng:NextNumber(14, 46)
		part(m, {
			Name = "Rock", Size = Vector3.new(rng:NextNumber(11, 19), h, rng:NextNumber(10, 17)),
			CFrame = CFrame.new(origin + Vector3.new(math.cos(a) * r, h * 0.3, math.sin(a) * r)) * CFrame.Angles(rng:NextNumber(-0.16, 0.16), a, rng:NextNumber(-0.16, 0.16)),
			Color = Color3.fromRGB(88, 82, 98):Lerp(Color3.fromRGB(132, 112, 108), rng:NextNumber()), Material = Enum.Material.Slate,
		})
	end
	-- One shrine pillar per element, so the theme reads from any camera angle.
	local tints = { Color3.fromRGB(255, 112, 48), Color3.fromRGB(66, 170, 255), Color3.fromRGB(150, 190, 84), Color3.fromRGB(214, 240, 255) }
	for i, tint in tints do
		local a = (i - 0.5) * math.pi / 2
		local at = origin + Vector3.new(math.cos(a) * 66, 0, math.sin(a) * 66)
		part(m, { Name = "Pillar", Size = Vector3.new(6, 34, 6), Position = at + Vector3.new(0, 17, 0), Color = Color3.fromRGB(70, 66, 80), Material = Enum.Material.Basalt })
		local gem = part(m, { Name = "Gem", Size = Vector3.new(5, 5, 5), CFrame = CFrame.new(at + Vector3.new(0, 39, 0)) * CFrame.Angles(math.pi / 4, 0, math.pi / 4), Color = tint, Material = Enum.Material.Neon, CanCollide = false })
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = tint, 46, 2
		light.Parent = gem
	end
	m.Parent = workspace
	return m, origin
end
return World
