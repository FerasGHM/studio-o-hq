--!strict
-- What stands around each arena. Plaza Ring keeps fx/Scene's own; the others are here by arena id.
-- A scenery is built on each player's own device, stops nobody and stays outside the ring where the
-- fight is. Sceneries[id](origin, folder) builds it and returns where falling water is heard, or nil.
-- Every look follows plan/modes.md: Emberhold burns, Tidewatch is a lagoon, Stonereach is cut stone,
-- Skyhaven floats in the wind, The Crossing joins the four.
local Terrain = workspace.Terrain
local Scene = require(script.Parent.Parent.fx.Scene)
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

---------------------------------------------------------------- Emberhold Terrace: a town on the steps of a volcano, at dusk
local Sceneries: { [string]: (Vector3, Instance) -> Vector3? } = {}
function Sceneries.EmberholdTerrace(origin, f)
	Scene.light({ clock = 17.35, bright = 1.9, expose = 0.05, ambient = rgb(128, 100, 100), outdoor = rgb(150, 122, 122), air = rgb(255, 190, 140), decay = rgb(150, 70, 60), haze = 1.9, density = 0.32, glare = 0.5, tint = rgb(255, 242, 228), sat = 0.08 })
	local rng = Random.new(3)
	local function height(x: number, z: number, r: number): number
		local a = math.atan2(z, x)
		local s = (r + math.noise(math.cos(a) * 1.7, math.sin(a) * 1.7, 4) * 26 - 76) / 21
		return if s < 0 then 0 else (math.min(math.floor(s), 4) + (if s < 5 then smooth(0, 0.2, s % 1) else 1)) * 7
	end
	-- Five rivers of lava run down from the rim.
	local function river(x: number, z: number, r: number): boolean
		local a = math.atan2(z, x) + math.noise(r * 0.03, 7) * 0.5
		return r > 78 and math.abs((a / TAU * 5) % 1 - 0.5) < 2.4 / r
	end
	paint(origin, f, {
		from = 60, side = 112, depth = 22, height = height,
		top = function(x, z, h)
			if river(x, z, math.sqrt(x * x + z * z)) then return M.CrackedLava end
			-- Grass on the flat of each step, dark rock on its face
			return if h % 7 > 0.4 and h % 7 < 6.8 then M.Basalt elseif math.noise(x * 0.035, z * 0.035, 9) > -0.22 then M.Grass else M.Ground
		end,
	})
	rim(f, origin, 62.5, rgb(92, 72, 74), M.Basalt, function() return rgb(255, 120, 50) end)
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		gate(f, facing(origin, a, 76), 1, rgb(186, 48, 40), rgb(255, 150, 60))
		for s = -1, 1, 2 do
			local p = origin + at(a + s * 0.36, 67)
			part(f, Vector3.new(1.8, 4.4, 1.8), CFrame.new(p + Vector3.new(0, 2.2, 0)), rgb(70, 56, 58), M.Basalt)
			part(f, Vector3.new(1.2, 5, 5), CFrame.new(p + Vector3.new(0, 4.8, 0)) * CFrame.Angles(0, 0, math.pi / 2), GOLD, M.Metal, TUBE)
			flame(f, p + Vector3.new(0, 5.4, 0), 6.5)
		end
	end
	-- Houses stand on the steps, looking down at the fight.
	for i = 1, 22 do
		local a = i / 22 * TAU + rng:NextNumber(-0.08, 0.08)
		local r = 92 + (i % 3) * 21 + rng:NextNumber(-3, 3)
		local p = at(a, r)
		house(f, facing(origin, a, r, height(p.X, p.Z, r)), rng:NextNumber(12, 17), rng:NextNumber(7, 10), rng:NextNumber(10, 13), rgb(214, 186, 150):Lerp(rgb(170, 120, 96), rng:NextNumber()), rgb(168, 52, 40):Lerp(rgb(98, 40, 44), rng:NextNumber()), rgb(255, 196, 104))
	end
	-- Strings of lanterns between tall poles.
	for i = 1, 12 do
		local a, b = origin + at(i / 12 * TAU, 71, 12), origin + at((i + 1) / 12 * TAU, 71, 12)
		part(f, Vector3.new(0.7, 13, 0.7), CFrame.new(a - Vector3.new(0, 6, 0)), WOOD, M.Wood)
		for k = 1, 4 do
			local p = a:Lerp(b, k / 5) - Vector3.new(0, math.sin(k / 5 * math.pi) * 2.6, 0)
			part(f, Vector3.new(1.3, 1.6, 1.3), CFrame.new(p), if k % 2 == 0 then rgb(255, 176, 84) else rgb(255, 104, 66), M.Neon, BALL)
		end
	end
	volcano(f, origin + at(0.3, 232, 0), origin, 1.5)
	return nil
end

---------------------------------------------------------------- Tidewatch Pools: a sandbank in a lagoon at noon
function Sceneries.TidewatchPools(origin, f)
	Scene.light({ clock = 12.4, bright = 2.3, ambient = rgb(112, 124, 134), outdoor = rgb(136, 150, 162), air = rgb(196, 232, 246), decay = rgb(120, 180, 214), haze = 1, density = 0.27, tint = rgb(248, 253, 255), sat = 0.1 })
	local rng = Random.new(8)
	local function height(x: number, z: number, r: number): number
		local shore = 0.4 - smooth(68, 88, r + math.noise(x * 0.03, z * 0.03, 6) * 22) * 17
		local n = math.noise(x * 0.018, z * 0.018, 12)
		return shore + smooth(96, 130, r) * math.max(0, n - 0.12) * 120
	end
	paint(origin, f, {
		from = 60, side = 120, depth = 18, height = height, water = function() return true end,
		top = function(x, z, h) return if h < 2.5 then M.Sand elseif h > 26 then M.Rock else M.LeafyGrass end,
	})
	rim(f, origin, 62.5, rgb(222, 214, 196), M.Limestone, function() return rgb(70, 190, 255) end)
	-- Jetties run out to huts on stilts.
	for i = 0, 3 do
		local a = i * math.pi / 2 + 0.5
		local cf = facing(origin, a, 66)
		for k = 0, 11 do
			part(f, Vector3.new(6, 0.4, 3.6), cf * CFrame.new(0, 2.2, k * 4), rgb(176, 134, 92):Lerp(rgb(140, 104, 72), rng:NextNumber()), M.WoodPlanks)
			if k % 3 == 0 then for s = -1, 1, 2 do part(f, Vector3.new(0.8, 12, 0.8), cf * CFrame.new(s * 3.2, -2, k * 4), WOOD, M.Wood) end end
		end
		part(f, Vector3.new(20, 0.8, 18), cf * CFrame.new(0, 2.3, 56), rgb(168, 126, 86), M.WoodPlanks)
		for sx = -1, 1, 2 do for sz = -1, 1, 2 do part(f, Vector3.new(1.2, 18, 1.2), cf * CFrame.new(sx * 9, -5, 56 + sz * 8), WOOD, M.Wood) end end
		house(f, cf * CFrame.new(0, 2.8, 57), 13, 7.5, 11, rgb(236, 226, 204), rgb(44, 120, 150), rgb(255, 226, 160))
	end
	for i = 1, 20 do
		local a = i / 20 * TAU + rng:NextNumber(-0.1, 0.1)
		local p = at(a, rng:NextNumber(68, 76))
		local h = height(p.X, p.Z, p.Magnitude)
		if h > -1.5 then palm(f, origin + p + Vector3.new(0, h - 0.6, 0), rng:NextNumber(15, 22), rng:NextNumber(0, TAU), rng) end
	end
	-- Sea stacks with green caps, and the great fall between two of them.
	for i = 1, 9 do
		local a, r = i / 9 * TAU + 0.3, rng:NextNumber(150, 205)
		local h = rng:NextNumber(34, 70)
		local w = rng:NextNumber(13, 22)
		for k = 0, 4 do add("cylinder", CFrame.new(origin + at(a, r, h * (k + 0.5) / 5 - 8) + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3))), h / 5 + 2, w * (1 - math.abs(k - 3) * 0.08), M.Rock) end
		add("cylinder", CFrame.new(origin + at(a, r, h - 6)), 5, w + 1, M.LeafyGrass)
	end
	local far = facing(origin, math.pi * 1.5, 134, -4)
	add("block", far * CFrame.new(0, 26, 14), Vector3.new(104, 60, 22), M.Rock)
	add("block", far * CFrame.new(0, 57, 14), Vector3.new(108, 6, 26), M.LeafyGrass)
	for k = -1, 1 do fall(f, far * CFrame.new(k * 32, 2, 1.5), 15 - math.abs(k) * 3, 55) end
	-- A ring of pale stone standing in the water: the moon gate.
	local moon = facing(origin, math.pi / 2 - 0.2, 104, 10)
	for k = 1, 24 do
		local a = k / 24 * TAU
		part(f, Vector3.new(4.9, 3.4, 4), moon * CFrame.new(math.cos(a) * 17, math.sin(a) * 17, 0) * CFrame.Angles(0, 0, a + math.pi / 2), rgb(228, 226, 214), M.Limestone)
		if k % 2 == 0 then part(f, Vector3.new(3, 0.4, 0.3), moon * CFrame.new(math.cos(a) * 15.2, math.sin(a) * 15.2, -2) * CFrame.Angles(0, 0, a + math.pi / 2), rgb(110, 214, 255), M.Neon) end
	end
	return origin + at(math.pi * 1.5, 128, 8)
end

---------------------------------------------------------------- Stonereach Quarry: the floor of a pit, cut in steps, in dry afternoon light
function Sceneries.StonereachQuarry(origin, f)
	Scene.light({ clock = 15.4, bright = 2.2, ambient = rgb(122, 112, 104), outdoor = rgb(150, 138, 124), air = rgb(232, 210, 176), decay = rgb(176, 142, 104), haze = 1.7, density = 0.3, tint = rgb(255, 248, 234), sat = 0.02, contrast = 0.1 })
	local rng = Random.new(5)
	-- Straight cuts: the pit has corners, as a quarry does.
	local function cut(x: number, z: number): number return math.max(math.abs(x), math.abs(z), (math.abs(x) + math.abs(z)) * 0.78) + math.noise(x * 0.012, z * 0.012, 3) * 16 end
	local function height(x: number, z: number): number
		local d = cut(x, z)
		if d < 76 then return 0 end
		local s = (d - 76) / 15
		return math.min((math.floor(s) + smooth(0, 0.12, s % 1)) * 13, 54 + math.noise(x * 0.03, z * 0.03, 7) * 14)
	end
	paint(origin, f, {
		from = 60, side = 112, depth = 26, height = height,
		top = function(x, z, h)
			if h > 48 then return if math.noise(x * 0.05, z * 0.05, 2) > -0.1 then M.Grass else M.Ground end
			if h < 1 then return if math.noise(x * 0.06, z * 0.06, 5) > 0 then M.Sand else M.Limestone end
			return if math.floor(h / 13) % 2 == 0 then M.Limestone else M.Sandstone
		end,
	})
	rim(f, origin, 62.5, rgb(188, 172, 146), M.Limestone, function(a) return if math.floor(a / 0.4) % 2 == 0 then rgb(150, 196, 84) else rgb(232, 196, 110) end)
	-- Cut blocks waiting to be taken away
	for _ = 1, 16 do
		local a = rng:NextNumber(0, TAU)
		local cf = CFrame.new(origin + at(a, rng:NextNumber(67, 74))) * CFrame.Angles(0, rng:NextNumber(0, 3), 0)
		local s = rng:NextNumber(3.5, 6)
		for k = 0, rng:NextInteger(0, 2) do part(f, Vector3.new(s * 1.5, s, s), cf * CFrame.new(0, s / 2 + k * s, 0) * CFrame.Angles(0, k * 0.3, 0), rgb(206, 192, 166):Lerp(rgb(164, 150, 128), rng:NextNumber()), M.Limestone) end
	end
	-- Cranes: a mast, a boom over the pit, and a block swinging from it
	for i = 0, 3 do
		local a = i * math.pi / 2 + 0.75
		local p = at(a, 98)
		local cf = facing(origin, a, 98, height(p.X, p.Z) - 1)
		part(f, Vector3.new(2.2, 34, 2.2), cf * CFrame.new(0, 17, 0), WOOD, M.Wood)
		part(f, Vector3.new(1.7, 1.7, 44), cf * CFrame.new(0, 33, -11) * CFrame.Angles(0.16, 0, 0), WOOD, M.Wood)
		for s = -1, 1, 2 do part(f, Vector3.new(1, 24, 1), cf * CFrame.new(s * 5, 11, 2) * CFrame.Angles(0, 0, s * 0.42), WOOD, M.Wood) end
		part(f, Vector3.new(6, 5, 5), cf * CFrame.new(0, 28, 10), rgb(120, 112, 100), M.Slate)
		local rope = part(f, Vector3.new(0.35, 20, 0.35), cf, rgb(196, 170, 120), M.Fabric)
		local load = part(f, Vector3.new(7, 5, 5), cf, rgb(210, 196, 170), M.Limestone)
		Scene.move(function(t)
			local swing = cf * CFrame.new(0, 36, -31) * CFrame.Angles(math.sin(t * 0.7 + i) * 0.06, t * 0.1, math.cos(t * 0.6 + i) * 0.06)
			rope.CFrame, load.CFrame = swing * CFrame.new(0, -10, 0), swing * CFrame.new(0, -22, 0)
		end)
	end
	-- Scaffolds against the cuts
	for i = 1, 8 do
		local a = i / 8 * TAU + 0.2
		local p = at(a, 84)
		local cf = facing(origin, a, 84, height(p.X, p.Z) - 2)
		for level = 1, 3 do part(f, Vector3.new(14, 0.5, 4), cf * CFrame.new(0, level * 6, 0), rgb(168, 130, 90), M.WoodPlanks) end
		for s = -1, 1 do part(f, Vector3.new(0.7, 20, 0.7), cf * CFrame.new(s * 6.6, 10, -1.7), WOOD, M.Wood) end
		part(f, Vector3.new(1.2, 21, 0.3), cf * CFrame.new(3.4, 10, -2.6) * CFrame.Angles(0.12, 0, 0), WOOD, M.Wood)
	end
	-- The guardian nobody finished: a head and two hands coming out of the far wall
	local face = facing(origin, math.pi * 1.5, 92, 7)
	local grey, dark = rgb(198, 184, 158), rgb(150, 138, 118)
	part(f, Vector3.new(38, 46, 26), face * CFrame.new(0, 28, 6), grey, M.Limestone)
	part(f, Vector3.new(42, 8, 30), face * CFrame.new(0, 46, 4), dark, M.Slate)
	part(f, Vector3.new(7, 17, 7), face * CFrame.new(0, 28, -9) * CFrame.Angles(-0.14, 0, 0), grey, M.Limestone)
	part(f, Vector3.new(20, 3, 3), face * CFrame.new(0, 14.5, -8), dark, M.Slate)
	part(f, Vector3.new(30, 9, 24), face * CFrame.new(0, 5, 3), grey, M.Limestone)
	for s = -1, 1, 2 do
		part(f, Vector3.new(12, 3.4, 3), face * CFrame.new(s * 10, 40, -8) * CFrame.Angles(0, 0, s * -0.16), dark, M.Slate)
		part(f, Vector3.new(8, 3, 1), face * CFrame.new(s * 10, 35.5, -7), rgb(168, 216, 96), M.Neon)
		part(f, Vector3.new(6, 22, 14), face * CFrame.new(s * 21, 28, 6), dark, M.Limestone)
		part(f, Vector3.new(16, 8, 18), face * CFrame.new(s * 36, 5, -10), grey, M.Limestone)
		for k = 0, 3 do part(f, Vector3.new(3.4, 6, 11), face * CFrame.new(s * 36 + (k - 1.5) * 4, 4, -23), grey:Lerp(dark, k % 2 * 0.4), M.Limestone) end
	end
	return nil
end

---------------------------------------------------------------- Skyhaven Garden: a lawn on an island above the clouds, in a steady wind
function Sceneries.SkyhavenGarden(origin, f)
	Scene.light({ clock = 9.6, bright = 2.3, ambient = rgb(128, 134, 150), outdoor = rgb(156, 166, 186), air = rgb(214, 234, 255), decay = rgb(172, 200, 236), haze = 1.4, density = 0.25, tint = rgb(252, 252, 255), sat = 0.1 })
	local rng = Random.new(11)
	local function height(x: number, z: number, r: number): number
		local shore = 93 + math.noise(x * 0.025, z * 0.025, 9) * 22
		return if r > shore then -99 else smooth(66, 80, r) * 4 * (0.6 + math.noise(x * 0.05, z * 0.05, 1))
	end
	paint(origin, f, { from = 60, side = 56, depth = 9, height = height, top = function(_, _, h) return if h > 1.6 then M.LeafyGrass else M.Grass end })
	-- The rock the garden stands on
	for k = 0, 4 do add("cylinder", CFrame.new(origin - Vector3.new(0, 28 + k * 13, 0)), 14, 84 - k * 16, if k % 2 == 0 then M.Slate else M.Rock) end
	rim(f, origin, 62.5, rgb(236, 238, 244), M.Marble, function() return rgb(200, 240, 255) end)
	-- White columns round the lawn, with an arch open to the sky every third one
	local n = 27
	for i = 1, n do
		local cf = facing(origin, i / n * TAU, 70)
		if i % 3 ~= 0 then
			part(f, Vector3.new(4, 1.8, 4), cf * CFrame.new(0, 1.4, 0), rgb(214, 218, 228), M.Marble)
			part(f, Vector3.new(16, 2.6, 2.6), cf * CFrame.new(0, 10.6, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(244, 246, 250), M.Marble, TUBE)
			part(f, Vector3.new(4, 1.2, 4), cf * CFrame.new(0, 19, 0), GOLD, M.Metal)
		else
			part(f, Vector3.new(1, 0.6, 1), cf * CFrame.new(0, 1.8, 0), rgb(214, 218, 228), M.Marble)
		end
		if i % 3 == 1 then part(f, Vector3.new(21, 1.8, 3.4), facing(origin, (i + 0.5) / n * TAU, 70, 20.4), rgb(232, 236, 244), M.Marble) end
	end
	-- Everything that hangs loose streams the way the wind bends projectiles: towards +z.
	for i = 1, 16 do
		local base = origin + at(i / 16 * TAU + 0.12, 76)
		part(f, Vector3.new(0.5, 17, 0.5), CFrame.new(base + Vector3.new(0, 9, 0)), GOLD, M.Metal)
		local tint = if i % 3 == 0 then rgb(128, 200, 222) elseif i % 3 == 1 then WHITE else rgb(250, 196, 214)
		for k = 0, 2 do
			local cloth = part(f, Vector3.new(0.15, 3.4 - k * 0.7, 3.6), CFrame.new(base), tint, M.SmoothPlastic)
			Scene.move(function(t)
				local wave = math.sin(t * 5 - k * 1.1 + i)
				cloth.CFrame = CFrame.new(base + Vector3.new(wave * 0.35 * (k + 0.4), 15.4 - k * 0.35, 1.9 + k * 3.3)) * CFrame.Angles(0, wave * 0.22, 0)
			end)
		end
	end
	local petals = part(f, Vector3.new(120, 1, 1), CFrame.new(origin + Vector3.new(0, 16, -70)), WHITE, M.SmoothPlastic)
	petals.Transparency = 1
	local e = smoke(petals, "sparkles_main.dds", rgb(255, 206, 224), WHITE, 0.7, 14, 6, 20, 0.1, 0.1)
	e.EmissionDirection, e.SpreadAngle, e.Acceleration = Enum.NormalId.Back, Vector2.new(14, 6), Vector3.new(0, -1.2, 0)
	for i = 1, 18 do
		local a = i / 18 * TAU + 0.05
		local p = at(a, rng:NextNumber(73, 79))
		if height(p.X, p.Z, p.Magnitude) > 0 then tree(f, origin + p + Vector3.new(0, 1.5, 0), rng:NextNumber(8, 12), if i % 3 == 0 then rgb(240, 180, 204) elseif i % 3 == 1 then rgb(250, 214, 226) else rgb(128, 186, 116), rng) end
	end
	-- Other islands, near and far, some with windmills or falling water
	for i = 1, 11 do
		local p = origin + at(i / 11 * TAU + 0.2, rng:NextNumber(125, 215), rng:NextNumber(-14, 46))
		local r = rng:NextNumber(12, 24)
		island(p, r)
		tree(f, p + Vector3.new(r * 0.4, 3, 0), rng:NextNumber(9, 14), if i % 2 == 0 then rgb(240, 180, 204) else rgb(128, 186, 116), rng)
		if i % 3 == 0 then windmill(f, CFrame.lookAt(p + Vector3.new(0, 2, 0), Vector3.new(origin.X, p.Y + 2, origin.Z)), 20, i)
		elseif i % 3 == 1 then fall(f, CFrame.lookAt(p, Vector3.new(origin.X, p.Y, origin.Z)) * CFrame.new(0, -46, -r - 1), 5, 48) end
	end
	-- The sea of cloud
	for i = 1, 46 do
		local p = origin + at(i * 2.4, 60 + i * 6.4, -64 + rng:NextNumber(-10, 6))
		local w = rng:NextNumber(70, 130)
		local c = part(f, Vector3.new(w, w * 0.34, w), CFrame.new(p), WHITE:Lerp(rgb(206, 220, 242), rng:NextNumber()), M.SmoothPlastic)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType, mesh.Parent = Enum.MeshType.Sphere, c
	end
	return nil
end

---------------------------------------------------------------- The Crossing: the Brawl's arena, twice as wide, where the four lands meet
-- Fire is the +x +z quarter, then Water, Earth and Air, turning anticlockwise, as on its floor.
function Sceneries.TheCrossing(origin, f)
	local rng = Random.new(17)
	local function land(x: number, z: number): number
		local a = math.atan2(z, x) + math.noise(x * 0.014, z * 0.014, 5) * 0.35
		return math.floor(a / (math.pi / 2)) % 4 + 1
	end
	local function height(x: number, z: number, r: number): number
		local which = land(x, z)
		if which == 2 then return 0.4 - smooth(130, 150, r) * 12 + smooth(205, 260, r) * (20 + 60 * math.abs(math.noise(x * 0.015, z * 0.015, 8))) end
		if which == 3 then -- cut steps
			local s = (r + math.noise(x * 0.02, z * 0.02, 3) * 30 - 140) / 18
			return if s < 0 then 0 else math.min(60, (math.floor(s) + smooth(0, 0.2, s % 1)) * 12)
		end
		local hills = smooth(134, 180, r) * (8 + 18 * (0.5 + math.noise(x * 0.02, z * 0.02, 1.7)))
		return hills + smooth(190, 270, r) * 60 * math.abs(math.noise(x * 0.012, z * 0.012, 8.2))
	end
	paint(origin, f, {
		from = 120, side = 160, depth = 22, height = height, water = function(x, z) return land(x, z) == 2 end,
		top = function(x, z, h)
			local which, n = land(x, z), math.noise(x * 0.05, z * 0.05, 3)
			if which == 1 then return if math.abs(math.noise(x * 0.026, z * 0.026, 20)) < 0.04 and h > 2 then M.CrackedLava else M.Basalt
			elseif which == 2 then return if h < 2 then M.Sand else M.LeafyGrass
			elseif which == 3 then return if h > 50 or n > 0.25 then M.Grass elseif math.floor(h / 12) % 2 == 0 then M.Limestone else M.Sandstone end
			return if h > 20 + n * 10 then M.Snow elseif n > 0 then M.Grass else M.Slate
		end,
	})
	rim(f, origin, 122.5, STONE, M.Limestone, function(a) return Scene.TINT[math.floor(a / (math.pi / 2)) % 4 + 1] end)
	local COLOR = { rgb(186, 48, 40), rgb(48, 116, 160), rgb(132, 118, 88), rgb(232, 236, 244) }
	for i = 1, 4 do
		local a = (i - 0.5) * math.pi / 2
		gate(f, facing(origin, a, 140), 1.7, COLOR[i], Scene.TINT[i])
		for s = -1, 1, 2 do gate(f, facing(origin, a + s * 0.42, 136), 0.9, COLOR[i], Scene.TINT[i]) end
	end
	-- Fire: braziers, houses, the volcano
	for i = 1, 7 do
		local a = i / 8 * math.pi / 2
		local p = origin + at(a, 128)
		part(f, Vector3.new(2, 5, 2), CFrame.new(p + Vector3.new(0, 2.4, 0)), rgb(70, 56, 58), M.Basalt)
		flame(f, p + Vector3.new(0, 5.4, 0), 8)
		if i % 2 == 0 then
			local q = at(a, 168)
			house(f, facing(origin, a, 168, height(q.X, q.Z, 168) - 1), 16, 10, 12, rgb(200, 160, 126), rgb(158, 48, 40), rgb(255, 196, 104))
		end
	end
	volcano(f, origin + at(math.pi / 4, 262, 4), origin, 1.35)
	-- Water: palms on the beach, three great falls behind the lagoon
	for i = 1, 9 do palm(f, origin + at(math.pi / 2 + i / 10 * math.pi / 2, rng:NextNumber(127, 133), 1), rng:NextNumber(17, 24), rng:NextNumber(0, TAU), rng) end
	local cliff = facing(origin, math.pi * 0.75, 208, -4)
	add("block", cliff * CFrame.new(0, 34, 16), Vector3.new(150, 76, 26), M.Rock)
	add("block", cliff * CFrame.new(0, 73, 16), Vector3.new(154, 6, 30), M.LeafyGrass)
	for k = -1, 1 do fall(f, cliff * CFrame.new(k * 44, 2, 1.5), 22 - math.abs(k) * 5, 70) end
	-- Earth: old trees and standing stones
	for i = 1, 12 do
		local a = math.pi + i / 13 * math.pi / 2
		local q = at(a, 132 + i % 3 * 12)
		local p = origin + q + Vector3.new(0, math.max(1, height(q.X, q.Z, q.Magnitude) - 1), 0)
		if i % 2 == 0 then tree(f, p, rng:NextNumber(15, 23), rgb(94, 150, 66), rng)
		else part(f, Vector3.new(5, rng:NextNumber(12, 20), 4), CFrame.new(p + Vector3.new(0, 6, 0)) * CFrame.Angles(rng:NextNumber(-0.12, 0.12), a, rng:NextNumber(-0.12, 0.12)), rgb(158, 144, 120), M.Rock) end
	end
	-- Air: windmills, flags and islands overhead
	for i = 1, 3 do
		local a = math.pi * 1.5 + i / 4 * math.pi / 2
		local q = at(a, 176)
		windmill(f, facing(origin, a, 176, height(q.X, q.Z, 176) - 2), 32 + i * 4, i)
		island(origin + at(a + 0.15, 215 + i * 12, 74 + i * 10), 16 + i * 2)
	end
	for i = 1, 9 do
		local base = origin + at(math.pi * 1.5 + i / 10 * math.pi / 2, 129)
		part(f, Vector3.new(0.5, 16, 0.5), CFrame.new(base + Vector3.new(0, 8, 0)), GOLD, M.Metal)
		local cloth = part(f, Vector3.new(0.15, 6, 3), CFrame.new(base), if i % 2 == 0 then WHITE else rgb(128, 200, 222), M.SmoothPlastic)
		Scene.move(function(t) cloth.CFrame = CFrame.new(base + Vector3.new(0, 12.4, 0)) * CFrame.Angles(0, math.sin(t * 2.4 + i) * 0.35, 0) * CFrame.new(0, 0, 1.6) end)
	end
	return origin + at(math.pi * 0.75, 190, 10)
end

return Sceneries
