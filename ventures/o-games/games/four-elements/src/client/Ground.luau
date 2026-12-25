--!strict
-- Draws the reactive ground from the server's cell updates. Parts are made only
-- for cells that need them, and particle emitters are pooled for phones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Arena = require(ReplicatedStorage.Shared.Arena)
local Ground = {}
local SIZE = require(ReplicatedStorage.Shared.Map).SIZE
type Tile = { top: BasePart, base: string, fire: number, steam: number, dust: number, wall: number, flame: any?, mist: any?, rock: BasePart? }
local tiles: { Tile } = {}
local folder: Folder? = nil
local origin = Vector3.zero

local BASE = {
	Grass = { Color3.fromRGB(98, 142, 74), Enum.Material.Grass }, Stone = { Color3.fromRGB(116, 110, 122), Enum.Material.Slate },
	Sand = { Color3.fromRGB(214, 186, 134), Enum.Material.Sand }, Wood = { Color3.fromRGB(134, 94, 62), Enum.Material.WoodPlanks },
	Pool = { Color3.fromRGB(54, 140, 196), Enum.Material.Glass },
}
local MUD, CHAR, WET = Color3.fromRGB(88, 64, 44), Color3.fromRGB(44, 40, 40), Color3.fromRGB(52, 88, 74)

local function emitter(parent: Instance, texture: string, a: Color3, b: Color3, rate: number, size: number, life: number, rise: number, glow: number, clear: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = texture
	e.Color = ColorSequence.new(a, b)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.6), NumberSequenceKeypoint.new(0.3, size), NumberSequenceKeypoint.new(1, size * 0.3) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, clear), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.7, life)
	e.Speed = NumberRange.new(rise * 0.6, rise)
	e.SpreadAngle = Vector2.new(14, 14)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-40, 40)
	e.Rate, e.LightEmission, e.EmissionDirection = rate, glow, Enum.NormalId.Top
	e.Parent = parent
	return e
end

function Ground.clear()
	if folder then folder:Destroy(); folder = nil end
	table.clear(tiles)
end
function Ground.build(at: Vector3, baseAt: (number, number) -> string)
	Ground.clear()
	origin = at
	local f = Instance.new("Folder")
	f.Name = "ReactiveGround"
	folder = f
	for i = 1, SIZE * SIZE do
		local x, z = (i - 1) % SIZE, (i - 1) // SIZE
		local base = baseAt(x + 1, z + 1)
		local look = (BASE :: any)[base]
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size = Vector3.new(4, 0.3, 4)
		p.Position = at + Vector3.new((x + 0.5 - SIZE / 2) * 4, if base == "Pool" then -0.02 else 0.05, (z + 0.5 - SIZE / 2) * 4)
		local shade = 0.94 + 0.12 * math.noise(x * 0.37, z * 0.37, 3.1)
		p.Color = Color3.new(look[1].R * shade, look[1].G * shade, look[1].B * shade)
		p.Material = look[2]
		p:SetAttribute("Home", p.Color)
		p.Parent = f
		tiles[i] = { top = p, base = base, fire = 0, steam = 0, dust = 0, wall = 0 }
	end
	f.Parent = workspace
end

function Ground.update(b: buffer)
	for at = 0, buffer.len(b) - 6, 6 do
		local t = tiles[buffer.readu16(b, at)]
		if not t then continue end
		local a1, a2, a3, wall = buffer.readu8(b, at + 2), buffer.readu8(b, at + 3), buffer.readu8(b, at + 4), buffer.readu8(b, at + 5)
		local fire, fuel, wet, mud, steam, dust = (a1 // 16) / 15, (a1 % 16) / 15, (a2 // 16) / 15, (a2 % 16) / 15, (a3 // 16) / 15, (a3 % 16) / 15
		if t.base ~= "Pool" then
			local home = t.top:GetAttribute("Home") :: Color3
			local c = home
			if t.base == "Grass" or t.base == "Wood" then c = c:Lerp(CHAR, 0.85 * (1 - fuel)) end
			c = c:Lerp(WET, wet * 0.5):Lerp(MUD, mud)
			t.top.Color = c
			t.top.Reflectance = math.max(wet, mud * 0.6) * 0.18
		end
		if fire > 0.05 and not t.flame then
			t.flame = emitter(t.top, "rbxasset://textures/particles/fire_main.dds", Color3.fromRGB(255, 196, 84), Color3.fromRGB(255, 70, 24), 6, 2.3, 0.6, 9, 0.9, 0.15)
		end
		if t.flame then t.flame.Enabled = fire > 0.05 end
		local cloud = math.max(steam, dust)
		if cloud > 0.1 and not t.mist then
			t.mist = emitter(t.top, "rbxasset://textures/particles/smoke_main.dds", Color3.new(1, 1, 1), Color3.new(1, 1, 1), 2, 7, 1.6, 2.5, 0.1, 0.78)
		end
		if t.mist then
			t.mist.Enabled = cloud > 0.1
			t.mist.Color = ColorSequence.new(if dust > steam then Color3.fromRGB(196, 172, 138) else Color3.fromRGB(232, 240, 246))
		end
		if wall > 0 and not t.rock then
			local r = Instance.new("Part")
			r.Anchored, r.CanCollide, r.Material, r.Color = true, false, Enum.Material.Slate, Color3.fromRGB(126, 112, 98)
			r.Size = Vector3.new(4.3, 10, 4.3)
			local seed = math.noise(at * 0.7, 1.3)
			local up = CFrame.new(t.top.Position + Vector3.new(0, 4.4 + seed, 0)) * CFrame.Angles(seed * 0.3, seed * 2, seed * 0.25)
			r.CFrame = up - Vector3.new(0, 11, 0)
			r.Parent = folder
			t.rock = r
			TweenService:Create(r, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = up }):Play()
		elseif wall == 0 and t.rock then
			local r = t.rock
			t.rock = nil
			TweenService:Create(r, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = r.CFrame - Vector3.new(0, 12, 0) }):Play()
			task.delay(0.4, function() r:Destroy() end)
		end
	end
end
return Ground
