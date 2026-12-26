--!strict
-- Builds the arena geometry once per match slot. The ground itself is flat and
-- solid; each client draws the terrain and scenery (Scene, Ground).
local Map = require(game:GetService("ReplicatedStorage").Shared.rules.Map)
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
	-- The floor fighters stand on. Players see the terrain their own device draws at the same height.
	part(m, { Name = "Ground", Size = Vector3.new(span + 20, 6, span + 20), Position = origin - Vector3.new(0, 3, 0), Transparency = 1 })
	-- Eight invisible walls just inside the stone rim.
	for i = 0, 7 do
		part(m, { Name = "Bound", Size = Vector3.new(56, 90, 2), CFrame = CFrame.new(origin) * CFrame.Angles(0, i * math.pi / 4, 0) * CFrame.new(0, 45, -60), Transparency = 1 })
	end
	m.Parent = workspace
	return m, origin
end
return World
