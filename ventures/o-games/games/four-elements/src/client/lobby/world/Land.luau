--!strict
-- The country around the plaza, painted into Terrain on the player's own device: a volcano behind
-- Emberhold, sky cliffs behind Skyhaven, the sea behind Tidewatch, a canyon behind Stonereach and green
-- hills between them. `height` and `cover` are plain functions, so the tests and the pictures use them too.
local Layout = require(game:GetService("ReplicatedStorage").Shared.lobby.Layout)
local Land = {}
local M = Enum.Material
Land.SPAN = 320 -- studs from the centre to the edge
Land.LOW, Land.HIGH = -24, 104
Land.SEA = -3

local function smooth(a: number, b: number, x: number): number
	local k = math.clamp((x - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end
-- How much a direction belongs to each land: north fire, east air, south water, west earth.
local function shares(x: number, z: number): (number, number, number, number)
	local r = math.max(1, math.sqrt(x * x + z * z))
	local wob = math.noise(x * 0.012, z * 0.012, 4) * 0.22
	local nx, nz = x / r + wob, z / r - wob
	return smooth(0.74, 0.93, -nz), smooth(0.74, 0.93, nx), smooth(0.66, 0.9, nz), smooth(0.74, 0.93, -nx)
end
local function field(x: number, z: number): number -- 1 on the Event Ground and the way to it
	local w = Layout.Ways.event
	local ex, ez = Layout.at(w, 0, Layout.EVENT.out)
	local d = math.sqrt((x - ex) ^ 2 + (z - ez) ^ 2)
	local out, side = x * w.x + z * w.z, math.abs(-x * w.z + z * w.x)
	local lane = if out > 90 and out < Layout.EVENT.out then 1 - smooth(9, 22, side) else 0
	return math.max(1 - smooth(Layout.EVENT.radius, Layout.EVENT.radius + 26, d), lane)
end
Land.field = field

function Land.height(x: number, z: number): number
	local r = math.sqrt(x * x + z * z)
	if r < 97 then return -1.5 end
	local fire, air, water, earth = shares(x, z)
	local n, big = math.noise(x * 0.028, z * 0.028, 1.7), math.abs(math.noise(x * 0.011, z * 0.011, 8.2))
	local wild = math.max(0, 1 - fire - air - water - earth)
	local rise = smooth(102, 190, r)
	local far = smooth(170, 300, r)
	local h = wild * (rise * (5 + 9 * (0.5 + n)) + far * (18 + 58 * big))
	h += fire * (rise * (4 + 9 * math.abs(n)) + far * (26 + 40 * big))
	h += earth * (rise * 8 + math.floor(3 * far * (0.5 + big + n * 0.4)) * 20)
	h += air * (-20 * smooth(98, 122, r) + 8 * far * n)
	h += water * (-14 * smooth(106, 150, r) + 3 * n)
	-- The temples' own ground stays clear of hills.
	for _, t in Layout.Temples do
		local out, side = x * t.way.x + z * t.way.z, math.abs(-x * t.way.z + z * t.way.x)
		if out > 90 and out < 236 then
			local k = (1 - smooth(46, 74, side)) * (1 - smooth(196, 232, out))
			h += (math.min(h, 1) - h) * k
		end
	end
	local k = field(x, z)
	h += (0.6 + 0.5 * n - h) * k
	return h
end
function Land.cover(x: number, z: number, h: number): Enum.Material
	local fire, air, water, earth = shares(x, z)
	local n = math.noise(x * 0.05, z * 0.05, 3)
	if field(x, z) > 0.4 then return if n > 0.34 then M.LeafyGrass else M.Grass end
	local top = math.max(fire, air, water, earth)
	if top < 0.45 + n * 0.3 then return if h > 46 + n * 14 then M.Rock elseif n > 0.05 then M.LeafyGrass else M.Grass end
	if top == fire then return if math.abs(math.noise(x * 0.03, z * 0.03, 20)) < 0.035 then M.CrackedLava else M.Basalt
	elseif top == air then return if h < -10 then M.Slate elseif n > 0.1 then M.Grass else M.Slate
	elseif top == water then return M.Sand end
	return if h % 20 < 5 then M.Sandstone else M.Ground
end

function Land.colours(terrain: Terrain)
	for m, c in {
		[M.Grass] = Color3.fromRGB(116, 158, 78), [M.LeafyGrass] = Color3.fromRGB(88, 144, 76), [M.Sand] = Color3.fromRGB(226, 202, 150),
		[M.Basalt] = Color3.fromRGB(70, 58, 62), [M.CrackedLava] = Color3.fromRGB(238, 140, 62), [M.Rock] = Color3.fromRGB(134, 128, 124),
		[M.Slate] = Color3.fromRGB(172, 184, 204), [M.Ground] = Color3.fromRGB(196, 122, 78), [M.Sandstone] = Color3.fromRGB(226, 158, 104),
	} do terrain:SetMaterialColor(m, c) end
	terrain.WaterColor, terrain.WaterTransparency, terrain.WaterReflectance = Color3.fromRGB(26, 126, 160), 0.35, 0.5
	terrain.WaterWaveSize, terrain.WaterWaveSpeed = 0.1, 9
end

-- Extra shapes that a height cannot say: { kind, x, y, z, radius, height, material }, cylinders all.
type Extra = { x: number, y: number, z: number, r: number, h: number, m: Enum.Material }
function Land.extras(): { Extra }
	local out: { Extra } = {}
	local function add(x: number, y: number, z: number, r: number, h: number, m: Enum.Material) table.insert(out, { x = x, y = y, z = z, r = r, h = h, m = m }) end
	-- The volcano, a cone with a glowing mouth.
	local vx, vz = Layout.at(Layout.Temples.Fire.way, -34, 292)
	for i = 0, 9 do add(vx, 6 + i * 10, vz, 78 - i * 6.6, 11, M.Basalt) end
	add(vx, 106, vz, 13, 5, M.CrackedLava)
	-- Table mountains around the canyon.
	for i, s in { -92, 84, -40, 46 } do
		local x, z = Layout.at(Layout.Temples.Earth.way, s, if i > 2 then 296 else 226)
		local r, top = 26 + i * 3, if i > 2 then 5 else 3
		for j = 0, top do add(x, j * 16 + 6, z, r - j * 1.6 - (j % 2) * 2, 16.5, if j % 2 == 0 then M.Ground else M.Sandstone) end
	end
	-- Rocks out at sea.
	for i, s in { -96, 82, 122, -58 } do
		local x, z = Layout.at(Layout.Temples.Water.way, s, 214 + i * 19)
		for j = 0, 2 do add(x, -10 + j * 11, z, 15 - j * 3.4 + i, 12, if j == 2 then M.LeafyGrass else M.Rock) end
	end
	return out
end

-- Writes everything in strips, calling `breathe` between them.
function Land.paint(terrain: Terrain, breathe: () -> ())
	Land.colours(terrain)
	local side, depth, strip = Land.SPAN / 2, (Land.HIGH - Land.LOW) / 4, 8
	for x0 = 0, side - 1, strip do
		local mats, occ = table.create(strip), table.create(strip)
		for i = 1, strip do
			mats[i], occ[i] = table.create(depth), table.create(depth)
			for y = 1, depth do mats[i][y], occ[i][y] = table.create(side, M.Air), table.create(side, 0) end
			for zi = 1, side do
				local x, z = (x0 + i - 1) * 4 + 2 - Land.SPAN, (zi - 1) * 4 + 2 - Land.SPAN
				if x * x + z * z < 92 * 92 or x * x + z * z > Land.SPAN * Land.SPAN then continue end
				local h = Land.height(x, z)
				local top = Land.cover(x, z, h)
				for y = 1, math.min(depth, math.ceil((math.max(h, Land.SEA) - Land.LOW) / 4) + 1) do
					local low = Land.LOW + (y - 1) * 4
					local fill = math.clamp((h - 2 - low) / 4, 0, 1)
					if fill > 0.02 then
						if h - low < 24 then mats[i][y][zi], occ[i][y][zi] = top, fill end -- hollow far below, nobody sees it
					elseif low < Land.SEA then
						mats[i][y][zi], occ[i][y][zi] = M.Water, math.clamp((Land.SEA - low) / 4, 0, 1)
					end
				end
			end
		end
		local a = Vector3.new(x0 * 4 - Land.SPAN, Land.LOW, -Land.SPAN)
		terrain:WriteVoxels(Region3.new(a, a + Vector3.new(strip * 4, depth * 4, side * 4)), 4, mats, occ)
		breathe()
	end
	for _, e in Land.extras() do
		terrain:FillCylinder(CFrame.new(e.x, e.y, e.z), e.h, e.r, e.m)
		breathe()
	end
end
return Land
