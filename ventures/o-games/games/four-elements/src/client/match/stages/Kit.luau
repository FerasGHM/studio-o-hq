--!strict
-- What the arenas' surroundings are built from: land, water, houses, trees and the like. Nothing here
-- stops a fighter. Things that move are driven by Life.
local Terrain = workspace.Terrain
local Scene = require(script.Parent.Parent.Parent.fx.Scene)
local part, smoke = Scene.part, Scene.smoke
local M = Enum.Material
local BALL, TUBE = Enum.PartType.Ball, Enum.PartType.Cylinder
local rgb = Color3.fromRGB
local WHITE, BLACK, GOLD, STONE, WOOD = Color3.new(1, 1, 1), Color3.new(), rgb(212, 160, 74), rgb(196, 184, 162), rgb(120, 84, 58)
local TAU = math.pi * 2

type Land = {
	from: number, side: number, depth: number, -- from: distance where it begins; side and depth in 4-stud voxels
	height: (number, number, number) -> number, top: (number, number, number) -> Enum.Material, water: ((number, number) -> boolean)?,
}
local FLOOR = 24 -- studs below the arena where the land's own floor lies

local function smooth(a: number, b: number, x: number): number
	local k = math.clamp((x - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end
local function at(a: number, r: number, y: number?): Vector3 return Vector3.new(math.cos(a) * r, y or 0, math.sin(a) * r) end
-- A frame at this angle and distance, looking at the middle.
local function facing(origin: Vector3, a: number, r: number, y: number?): CFrame
	local p = origin + at(a, r, y)
	return CFrame.lookAt(p, Vector3.new(origin.X, p.Y, origin.Z))
end
-- Rock and islands added to the land. They wait until the land is painted, which would erase them.
local waiting: { () -> () } = {}
local function add(shape: "block" | "cylinder" | "ball", ...: any)
	local what = table.pack(...)
	table.insert(waiting, function()
		local T = Terrain :: any
		if shape == "block" then T:FillBlock(table.unpack(what)) elseif shape == "cylinder" then T:FillCylinder(table.unpack(what)) else T:FillBall(table.unpack(what)) end
	end)
end
-- Paints the hills some rows a frame, so a phone never stalls; stops when the arena is taken down.
-- Writing voxels also writes the air between them, so the ring, where fx/Ground lays the floor, is
-- left out: a row that crosses it is written in two pieces.
local function paint(origin: Vector3, folder: Instance, l: Land)
	local ROWS = 8 -- a frame
	local half = l.side * 2
	local after = {}
	waiting = after
	-- Cells first to last of one row across z.
	local function row(xi: number, first: number, last: number)
		local x = (xi - 1) * 4 + 2 - half
		local n = last - first + 1
		local mats, occ = table.create(l.depth), table.create(l.depth)
		for y = 1, l.depth do mats[y], occ[y] = table.create(n, M.Air), table.create(n, 0) end
		for zi = first, last do
			local z = (zi - 1) * 4 + 2 - half
			local r = math.sqrt(x * x + z * z)
			if r > half - 4 then continue end
			local h = l.height(x, z, r)
			local top, wet = l.top(x, z, h), l.water ~= nil and l.water(x, z)
			for y = 1, l.depth do
				local cell = (y - 1) * 4 - FLOOR
				local fill = math.clamp((h - 2 - cell) / 4, 0, 1) -- solid terrain draws 2 studs above its fill, see fx/Ground
				if fill > 0.02 then mats[y][zi - first + 1], occ[y][zi - first + 1] = top, fill
				elseif wet and cell < -1 then mats[y][zi - first + 1], occ[y][zi - first + 1] = M.Water, if cell >= -4 then 0.7 else 1 end
			end
		end
		local corner = origin + Vector3.new((xi - 1) * 4 - half, -FLOOR, (first - 1) * 4 - half)
		Terrain:WriteVoxels(Region3.new(corner, corner + Vector3.new(4, l.depth * 4, n * 4)), 4, { mats }, { occ })
	end
	task.spawn(function()
		for xi = 1, l.side do
			local x = (xi - 1) * 4 + 2 - half
			-- Cells of this row inside the ring, on each side of the middle.
			local inside = if math.abs(x) < l.from then math.ceil((math.sqrt(l.from * l.from - x * x) - 2) / 4) else 0
			if inside > 0 then
				row(xi, 1, l.side // 2 - inside)
				row(xi, l.side // 2 + inside + 1, l.side)
			else
				row(xi, 1, l.side)
			end
			if xi % ROWS == 0 then
				task.wait()
				if not folder:IsDescendantOf(workspace) then return end
			end
		end
		for _, fn in after do fn() end
	end)
end

---------------------------------------------------------------- Things that stand in more than one place
-- The low edge round the fight. `tint` lights a line on the inside.
local function rim(f: Instance, origin: Vector3, r: number, color: Color3, material: Enum.Material, tint: (number) -> Color3)
	local n = math.floor(r * 0.9 / 2) * 2
	for i = 1, n do
		local a = i / n * TAU
		local cf = facing(origin, a, r)
		local w = TAU * r / n + 0.5
		part(f, Vector3.new(w, 1.8, 2.6), cf * CFrame.new(0, 0.6, 0), color:Lerp(BLACK, i % 3 * 0.05), material)
		part(f, Vector3.new(w - 0.4, 0.25, 0.15), cf * CFrame.new(0, 1.05, -1.34), tint(a), M.Neon)
	end
end
local function flame(f: Instance, p: Vector3, size: number)
	local coal = part(f, Vector3.new(0.4, size * 0.6, size * 0.6), CFrame.new(p) * CFrame.Angles(0, 0, math.pi / 2), rgb(255, 150, 50), M.Neon, TUBE)
	local a = Instance.new("Attachment")
	a.Parent = coal
	a.WorldCFrame = CFrame.new(p)
	local fire = Instance.new("Fire")
	fire.Size, fire.Heat, fire.Color, fire.SecondaryColor = size, 10, rgb(255, 160, 60), rgb(220, 50, 20)
	fire.Parent = a
	Scene.torch(fire, p)
end
-- A house: walls, a two-sided roof with deep eaves, and a lit doorway towards the arena.
local function house(f: Instance, cf: CFrame, w: number, h: number, d: number, wall: Color3, roof: Color3, glow: Color3)
	part(f, Vector3.new(w + 1.5, 1.4, d + 1.5), cf * CFrame.new(0, 0.2, 0), rgb(96, 84, 84), M.Slate)
	part(f, Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, 0), wall, M.SmoothPlastic)
	for s = -1, 1, 2 do
		part(f, Vector3.new(0.9, h, 0.9), cf * CFrame.new(s * w / 2, h / 2, -d / 2), WOOD, M.Wood)
		part(f, Vector3.new(w + 4, 0.8, d * 0.78), cf * CFrame.new(0, h + d * 0.17, s * d * 0.31) * CFrame.Angles(s * 0.56, 0, 0), roof, M.SmoothPlastic)
	end
	part(f, Vector3.new(w + 5, 1, 1.2), cf * CFrame.new(0, h + d * 0.37, 0), roof:Lerp(BLACK, 0.35), M.SmoothPlastic)
	part(f, Vector3.new(w * 0.3, h * 0.6, 0.3), cf * CFrame.new(0, h * 0.32, -d / 2 - 0.1), glow, M.Neon)
end
-- Two posts and two beams, the way into every temple.
local function gate(f: Instance, cf: CFrame, size: number, color: Color3, tint: Color3)
	local function p(w: number, h: number, d: number, x: number, y: number, z: number, c: Color3, m: Enum.Material, lean: number?)
		part(f, Vector3.new(w, h, d) * size, cf * CFrame.new(x * size, y * size, z * size) * CFrame.Angles(0, 0, lean or 0), c, m)
	end
	for s = -1, 1, 2 do
		p(5.4, 3, 5.4, s * 10, 1.2, 0, STONE, M.Limestone)
		p(3, 20, 3, s * 10, 11, 0, color, M.SmoothPlastic, s * 0.05)
		p(0.4, 11, 0.4, s * 10, 11, -1.7, tint, M.Neon)
		p(6, 1.5, 4, s * 16, 23.4, 0, GOLD, M.Metal, s * 0.35)
	end
	p(29, 2, 4, 0, 22.4, 0, color, M.SmoothPlastic)
	p(22, 1.3, 3, 0, 18.4, 0, color, M.SmoothPlastic)
	p(3, 3, 1.2, 0, 20.4, -1.4, tint, M.Neon)
end
local function tree(f: Instance, p: Vector3, h: number, leaf: Color3, rng: Random)
	part(f, Vector3.new(h * 0.12, h, h * 0.12), CFrame.new(p + Vector3.new(0, h / 2 - 1, 0)) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), 0, rng:NextNumber(-0.1, 0.1)), WOOD, M.Wood)
	for k = 1, 4 do
		local r = h * rng:NextNumber(0.5, 0.68)
		local off = if k == 4 then Vector3.new(0, h * 0.26, 0) else at(k * 2.1 + rng:NextNumber(), h * 0.26, rng:NextNumber(-0.1, 0.12) * h)
		part(f, Vector3.new(r, r * 0.76, r), CFrame.new(p + Vector3.new(0, h, 0) + off), leaf:Lerp(WHITE, rng:NextNumber(0, 0.14)), M.Grass, BALL)
	end
end
local function palm(f: Instance, p: Vector3, h: number, turn: number, rng: Random)
	local cf = CFrame.new(p) * CFrame.Angles(0, turn, 0)
	for _ = 1, 4 do
		cf *= CFrame.Angles(0.09, 0, 0)
		part(f, Vector3.new(h / 4 + 0.6, 1.3, 1.3), cf * CFrame.new(0, h / 8, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(150, 116, 84), M.Wood, TUBE)
		cf *= CFrame.new(0, h / 4, 0)
	end
	for k = 1, 7 do
		local leaf = cf * CFrame.Angles(0, k / 7 * TAU, 0) * CFrame.Angles(rng:NextNumber(-0.05, 0.2), 0, 0)
		part(f, Vector3.new(1.9, 0.25, h * 0.32), leaf * CFrame.new(0, 0.5, -h * 0.16), rgb(84, 150, 74), M.Grass)
		part(f, Vector3.new(1.4, 0.2, h * 0.26), leaf * CFrame.new(0, 0.2, -h * 0.3) * CFrame.Angles(-0.55, 0, 0) * CFrame.new(0, 0, -h * 0.12), rgb(100, 166, 80), M.Grass)
	end
end
-- Water pouring from `h` studs up. cf stands at its foot and looks at the arena.
local function fall(f: Instance, cf: CFrame, w: number, h: number)
	local sheet = part(f, Vector3.new(w, h, 1), cf * CFrame.new(0, h / 2, 0), rgb(104, 184, 216), M.SmoothPlastic)
	sheet.Transparency = 0.12
	for k = -1, 1, 2 do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = Vector3.new(k * w * 0.22, h / 2, -1.2), Vector3.new(k * w * 0.22, -h / 2, -1.6)
		a.Parent, b.Parent = sheet, sheet
		local foam = Instance.new("Beam")
		foam.Attachment0, foam.Attachment1, foam.FaceCamera = a, b, true
		foam.Texture, foam.TextureMode = "rbxasset://textures/particles/smoke_main.dds", Enum.TextureMode.Wrap
		foam.TextureLength, foam.TextureSpeed, foam.Width0, foam.Width1 = 11 + k * 3, 1.3 + k * 0.3, w * 0.7, w * 0.8
		foam.Transparency, foam.LightInfluence, foam.Parent = NumberSequence.new(0.1), 0.6, sheet
	end
	local foot = part(f, Vector3.new(w, 1, 2), cf * CFrame.new(0, 0, -4), WHITE, M.SmoothPlastic)
	foot.Transparency = 1
	smoke(foot, "smoke_main.dds", WHITE, rgb(214, 240, 255), 12, 4, 2.4, 6, 0.2, 0.5)
end
-- A cone of rock with glowing runs and a column of smoke.
local function volcano(f: Instance, peak: Vector3, to: Vector3, size: number)
	for k = 0, 9 do add("cylinder", CFrame.new(peak + Vector3.new(0, (18 + k * 9) * size, 0)), 10 * size, (50 - k * 4.2) * size, M.Basalt) end
	add("cylinder", CFrame.new(peak + Vector3.new(0, 104 * size, 0)), 8, 9 * size, M.CrackedLava)
	local face = CFrame.lookAt(peak, Vector3.new(to.X, peak.Y, to.Z))
	for _, s in { -0.7, 0.05, 0.75 } do
		for k = 0, 24 do
			local y = 102 - k * 3.6
			add("ball", (face * CFrame.Angles(0, s + math.sin(k * 0.6 + s) * 0.12, 0) * CFrame.new(0, y * size, -(51.5 - (y - 18) / 9 * 4.2) * size)).Position, (2.6 + k * 0.06) * size, M.CrackedLava)
		end
	end
	local top = part(f, Vector3.one, CFrame.new(peak + Vector3.new(0, 108 * size, 0)), BLACK, M.SmoothPlastic)
	top.Transparency = 1
	smoke(top, "smoke_main.dds", rgb(255, 176, 120), rgb(120, 108, 116), 46 * size, 1.6, 12, 9, 0, 0.35)
end
-- An island in the air, narrowing downwards.
local function island(p: Vector3, r: number)
	for k = 0, 3 do add("cylinder", CFrame.new(p - Vector3.new(0, k * 5, 0)), 6, r * (1 - k * 0.24), if k == 0 then M.Grass else M.Slate) end
end
local function windmill(f: Instance, cf: CFrame, h: number, turn: number)
	part(f, Vector3.new(5, h, 5), cf * CFrame.new(0, h / 2, 0), rgb(238, 240, 246), M.SmoothPlastic)
	part(f, Vector3.new(6.4, 1.4, 6.4), cf * CFrame.new(0, h, 0), GOLD, M.Metal)
	part(f, Vector3.new(6, 6, 6), cf * CFrame.new(0, h + 1, 0), rgb(112, 170, 196), M.SmoothPlastic, BALL)
	for k = 0, 3 do
		local sail = part(f, Vector3.new(3, 13, 0.3), cf, rgb(250, 252, 255), M.SmoothPlastic)
		Scene.move(function(t) sail.CFrame = cf * CFrame.new(0, h - 2, -3.4) * CFrame.Angles(0, 0, t * 0.8 + k * math.pi / 2 + turn) * CFrame.new(0, 7.5, 0) end)
	end
end

return {
	Scene = Scene, part = part, smoke = smoke, M = M, BALL = BALL, TUBE = TUBE, rgb = rgb, WHITE = WHITE, BLACK = BLACK, GOLD = GOLD, STONE = STONE, WOOD = WOOD, TAU = TAU, smooth = smooth, at = at, facing = facing, add = add, paint = paint, rim = rim, flame = flame, house = house, gate = gate, tree = tree, palm = palm, fall = fall, volcano = volcano, island = island, windmill = windmill,
}
