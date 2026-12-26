--!strict
-- The reactive floor. Each 4-stud cell is one terrain voxel, so edges blend by themselves:
-- grass burns to lava-bright cracks, then scorched earth; water makes it lush, then mud.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Scene = require(script.Parent.Scene)
local Director = require(script.Parent.Director)
local Grand = require(script.Parent.Grand)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local Ground = {}
local SIZE = require(ReplicatedStorage.Shared.rules.Map).SIZE -- cells per side of the arena that stands now
local Terrain = workspace.Terrain
local M = Enum.Material
type Tile = { at: Vector3, base: string, now: Enum.Material, host: Attachment?, flame: ParticleEmitter?, embers: ParticleEmitter?, mist: ParticleEmitter?, rock: { BasePart }?, deck: BasePart? }
local tiles: { Tile } = {}
local burning: { [number]: boolean }, steaming: { [number]: boolean } = {}, {}
local walls: { [number]: Tile } = {}
local folder: Folder? = nil
local BASE = { Grass = M.Grass, Stone = M.Limestone, Sand = M.Sand, Wood = M.Grass, Pool = M.Water }

local function paint(t: Tile, m: Enum.Material)
	if t.now == m then return end
	t.now = m
	-- Solid terrain draws its surface 2 studs above what is filled, water draws it exactly there.
	local h = if m == M.Water then 3.8 else 2
	Terrain:FillBlock(CFrame.new(t.at - Vector3.new(0, 4 - h / 2, 0)), Vector3.new(4, h, 4), m)
end
local function host(t: Tile): Attachment
	local a = t.host
	if a then return a end
	local n = Instance.new("Attachment")
	-- Scattered inside the cell, so a blaze never looks like a grid.
	n.Position = t.at + Vector3.new(math.random() * 5 - 2.5, 0.1, math.random() * 5 - 2.5)
	n.Parent = Terrain
	t.host = n
	return n
end

function Ground.clear()
	if folder then folder:Destroy(); folder = nil end
	for _, t in tiles do if t.host then t.host:Destroy() end end
	table.clear(tiles)
	table.clear(burning)
	table.clear(steaming)
	table.clear(walls)
	Sfx.ground("fire", nil, 0)
	Sfx.ground("steam", nil, 0)
end
-- grid = cells per side. scene(origin, folder) draws the surroundings in place of Scene.build and
-- returns where water is heard falling, or nil.
function Ground.build(at: Vector3, baseAt: (number, number) -> string, grid: number?, scene: ((Vector3, Instance) -> Vector3?)?)
	Ground.clear()
	SIZE = grid or 30
	Director.reach = SIZE * 2 + 14
	local f = Instance.new("Folder")
	f.Name = "ReactiveGround"
	folder = f
	f.Parent = workspace
	Scene.begin()
	if scene then
		Sfx.ambience(scene(at, f) or at + Vector3.new(0, -500, 0)) -- far below: no water here
	else
		Scene.build(at, f)
		Sfx.ambience(Scene.falls(at))
	end
	-- Solid bed first, then the surface layer.
	Terrain:FillBlock(CFrame.new(at - Vector3.new(0, 6, 0)), Vector3.new(SIZE * 4, 4, SIZE * 4), M.Sand)
	for i = 1, SIZE * SIZE do
		local x, z = (i - 1) % SIZE, (i - 1) // SIZE
		local base = baseAt(x + 1, z + 1)
		local t: Tile = { at = at + Vector3.new((x + 0.5 - SIZE / 2) * 4, 0, (z + 0.5 - SIZE / 2) * 4), base = base, now = M.Air }
		tiles[i] = t
		if base == "Wood" then
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Size, p.Position, p.Material, p.Color = Vector3.new(3.9, 0.3, 3.9), t.at, M.WoodPlanks, Color3.fromRGB(176, 128, 84)
			p.Parent = f
			t.deck = p
		end
		if (t.at - at).Magnitude < SIZE * 2 + 6 then paint(t, (BASE :: any)[base]) end
	end
end

local function raise(t: Tile, at: number)
	-- Three leaning slabs instead of one box, low enough to see the fight over.
	local rock = {}
	for k = 1, 3 do
		local seed = math.noise(at * 0.7, k * 1.3)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
		p.Material, p.Color = M.Slate, Color3.fromRGB(150, 128, 102):Lerp(Color3.fromRGB(112, 94, 78), k / 3)
		local h = 7.5 - k * 1.1 + seed * 2
		p.Size = Vector3.new(2.9 - k * 0.2, h, 2.7)
		local up = CFrame.new(t.at + Vector3.new((k - 2) * 1.4, h * 0.4, seed)) * CFrame.Angles(seed * 0.4, seed * 3, (k - 2) * -0.14)
		p.CFrame, p.Parent = up - Vector3.new(0, h, 0), folder
		TweenService:Create(p, TweenInfo.new(0.12 + k * 0.03, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = up }):Play()
		table.insert(rock, p)
	end
	t.rock = rock
end
local function sinkRock(t: Tile)
	Sfx.play("crumble", t.at)
	for _, p in t.rock or {} do
		TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = p.CFrame - Vector3.new(0, 9, 0) }):Play()
		task.delay(0.4, function() p:Destroy() end)
	end
	t.rock = nil
end

-- Where the raised wall of a cell stands (its foot), if it stands.
function Ground.wallAt(cell: number): Vector3?
	local t = walls[cell]
	return if t then t.at else nil
end
-- Rock between the camera and a fighter turns to glass, so a wall never hides the fight.
-- And no floor flame burns right in front of the lens.
function Ground.see(eye: Vector3, ...: Vector3)
	for index in burning do
		local t = tiles[index]
		if t and t.flame then t.flame.Enabled = (t.at - eye).Magnitude > 6 end -- only right at the lens: the fire under your own feet must stay
	end
	local ends = { ... }
	for _, t in walls do
		local rock = t.rock
		if not rock then continue end
		local blocks = false
		for _, to in ends do
			local line = (to - eye) * Vector3.new(1, 0, 1)
			local far = math.max(line.Magnitude, 1)
			local k = (t.at - eye):Dot(line) / (far * far)
			-- Up to the body itself, by distance: somebody right behind the wall is the one it hides most.
			if k > -0.1 and k * far < far - 0.5 and ((t.at - eye) * Vector3.new(1, 0, 1) - line * k).Magnitude < 5.2 then blocks = true end
		end
		for _, p in rock do p.LocalTransparencyModifier += ((if blocks then 0.8 else 0) - p.LocalTransparencyModifier) * 0.2 end
	end
end

function Ground.update(b: buffer)
	for at = 0, buffer.len(b) - 6, 6 do
		local index = buffer.readu16(b, at)
		local t = tiles[index]
		if not t then continue end
		local a1, a2, a3, wall = buffer.readu8(b, at + 2), buffer.readu8(b, at + 3), buffer.readu8(b, at + 4), buffer.readu8(b, at + 5)
		local fire, fuel, wet, mud, steam, dust = (a1 // 16) / 15, (a1 % 16) / 15, (a2 // 16) / 15, (a2 % 16) / 15, (a3 // 16) / 15, (a3 % 16) / 15
		local burnt = (t.base == "Grass" or t.base == "Wood") and fuel < 0.6
		if t.base ~= "Pool" then
			paint(t, if fire > 0.05 then M.CrackedLava elseif mud > 0.25 then M.Mud elseif burnt then M.Ground elseif wet > 0.45 and t.base == "Grass" then M.LeafyGrass else (BASE :: any)[t.base])
		end
		if t.deck then t.deck.Color = Color3.fromRGB(52, 42, 38):Lerp(Color3.fromRGB(176, 128, 84), fuel) end
		-- One flame for every second cell keeps a full blaze cheap on phones.
		local x, z = (index - 1) % SIZE, (index - 1) // SIZE
		if fire > 0.05 and not t.flame and (x + z) % 2 == 0 then
			local big = 0.8 + math.random() * 0.6
			-- Knee high at most: the glowing floor warns you, the flames must not hide the legs in it.
			local flame = Grand.emitter(host(t), { tex = "flame", color = { Color3.fromRGB(255, 226, 140), Color3.fromRGB(255, 150, 50), Color3.fromRGB(150, 24, 8) }, size = { 0.5 * big, 0.95 * big, 0.12 }, clear = { 0.5, 0.15, 1 }, life = { 0.3, 0.55 }, speed = { 0.6, 1.7 }, spread = 14, rate = 9 * (Quality.level / 3), turn = 90, fall = Vector3.new(0, 1, 0), bright = 2 })
			flame.EmissionDirection = Enum.NormalId.Top
			t.flame = flame
			local e = Instance.new("ParticleEmitter")
			e.Texture, e.Color = "rbxasset://textures/particles/SquareParticle.png", ColorSequence.new(Color3.fromRGB(255, 214, 120), Color3.fromRGB(255, 90, 30))
			e.Size, e.LightEmission, e.Rate = NumberSequence.new(0.18, 0), 1, 3
			e.Lifetime, e.Speed, e.SpreadAngle, e.Acceleration = NumberRange.new(0.6, 1.2), NumberRange.new(5, 10), Vector2.new(30, 30), Vector3.new(2, 3, 0)
			e.Parent = host(t)
			t.embers = e
		end
		if t.flame then t.flame.Enabled = fire > 0.05 end
		if t.embers then t.embers.Enabled = fire > 0.05 end
		local cloud = math.max(steam, dust)
		if cloud > 0.1 and not t.mist and (x + z) % 2 == 0 then
			local e = Instance.new("ParticleEmitter")
			e.Texture, e.Rate, e.LightEmission = "rbxasset://textures/particles/smoke_main.dds", 2, 0.1
			e.Size = NumberSequence.new(3, 7)
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.78), NumberSequenceKeypoint.new(1, 1) })
			e.Lifetime, e.Speed, e.Rotation = NumberRange.new(1, 1.6), NumberRange.new(1.5, 3), NumberRange.new(0, 360)
			e.Parent = host(t)
			t.mist = e
		end
		if t.mist then
			t.mist.Enabled = cloud > 0.1
			t.mist.Color = ColorSequence.new(if dust > steam then Color3.fromRGB(214, 190, 154) else Color3.fromRGB(240, 246, 250))
		end
		if wall > 0 and not t.rock then raise(t, at); walls[index] = t elseif wall == 0 and t.rock then sinkRock(t); walls[index] = nil end
		burning[index], steaming[index] = if fire > 0.05 then true else nil, if steam > 0.2 then true else nil
	end
	for name, cells in { fire = burning, steam = steaming } do
		local sum, n = Vector3.zero, 0
		for index in cells do sum += tiles[index].at; n += 1 end
		Sfx.ground(name, if n > 0 then sum / n else nil, n)
	end
end
return Ground
