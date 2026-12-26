--!strict
-- Builds the arena geometry once per match slot. The ground itself is flat and
-- solid; each client draws the terrain and scenery (Scene, Ground).
local Map = require(game:GetService("ReplicatedStorage").Shared.rules.Map)
local World = {}
World.SPACING = 420 -- between arenas of 30 cells; larger ones stand in a row of their own

local function part(parent: Instance, props: { [string]: any }): BasePart
	local p: any = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do p[k] = v end
	p.Parent = parent
	return p
end

-- `grid` = cells per side, 30 unless given.
function World.build(slot: number, grid: number?): (Model, Vector3)
	local size = grid or Map.SIZE
	local origin = if size <= Map.SIZE then Vector3.new((slot - 1) * World.SPACING, 0, 0) else Vector3.new((slot - 1) * World.SPACING * 2, 0, 2000)
	local m = Instance.new("Model")
	m.Name = "Arena" .. slot
	local span = size * 4
	-- The floor fighters stand on. Players see the terrain their own device draws at the same height.
	part(m, { Name = "Ground", Size = Vector3.new(span + 20, 6, span + 20), Position = origin - Vector3.new(0, 3, 0), Transparency = 1 })
	-- Eight invisible walls just inside the stone rim.
	for i = 0, 7 do
		part(m, { Name = "Bound", Size = Vector3.new(span / 2 * 0.94, 90, 2), CFrame = CFrame.new(origin) * CFrame.Angles(0, i * math.pi / 4, 0) * CFrame.new(0, 45, -span / 2), Transparency = 1 })
	end
	m.Parent = workspace
	return m, origin
end
return World
