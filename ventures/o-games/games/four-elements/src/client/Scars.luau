--!strict
-- What a fight leaves behind: torn slabs, rubble, cracks and flattened ground. Everything is
-- made of the floor it came from, stays eight seconds and then sinks away. There are never
-- more than forty pieces in an arena: the oldest goes first.
local Grand = require(script.Parent.Grand)
local Quality = require(script.Parent.Quality)
local Tempo = require(script.Parent.Tempo)
local Scars = {}
local V, rnd = Vector3.new, math.random
local STAY, MOST = 8, 40

local folder = Instance.new("Folder")
folder.Name = "Scars"
folder.Parent = workspace

type Piece = { part: Part, rest: CFrame, gone: boolean }
local pieces: { Piece } = {}
local function sink(p: Piece)
	if p.gone then return end
	p.gone = true
	local i = table.find(pieces, p)
	if i then table.remove(pieces, i) end
	local from = p.part.CFrame
	Tempo.run(0.6, function(k) p.part.CFrame = from - V(0, (p.part.Size.Magnitude * 0.7) * k * k, 0) end, function() p.part:Destroy() end)
end
local function keep(part: Part): Piece
	local p = { part = part, rest = part.CFrame, gone = false }
	table.insert(pieces, p)
	if #pieces > MOST then sink(pieces[1]) end
	-- Counted in real time, so slow motion never makes the floor heal late.
	task.delay(STAY + rnd() * 0.6, sink, p)
	return p
end
function Scars.count(): number return #pieces end

-- The colour and material of the floor under a point, and its height.
local look = RaycastParams.new()
look.FilterType = Enum.RaycastFilterType.Exclude
function Scars.ground(at: Vector3): (Color3, Enum.Material, number)
	local skip: { Instance } = { folder }
	for _, name in { "Fighters", "Epic", "Grand", "Fx" } do
		local f = workspace:FindFirstChild(name)
		if f then table.insert(skip, f) end
	end
	for _, m in workspace:GetChildren() do if m:FindFirstChildOfClass("Humanoid") then table.insert(skip, m) end end
	look.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(at + V(0, 4, 0), V(0, -12, 0), look)
	if not hit then return Color3.fromRGB(104, 92, 80), Enum.Material.Slate, at.Y end
	if hit.Instance == workspace.Terrain then
		local good, c = pcall(function() return workspace.Terrain:GetMaterialColor(hit.Material) end)
		return if good then c else Color3.fromRGB(104, 92, 80), hit.Material, hit.Position.Y
	end
	return (hit.Instance :: BasePart).Color, hit.Material, hit.Position.Y
end
-- Under grass there is earth, and torn-up earth is brown and lighter than the shade it lies in.
local GRASS = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true }
local function torn(c: Color3, m: Enum.Material): (Color3, Enum.Material)
	if GRASS[m] then return Color3.fromRGB(150, 112, 78):Lerp(Color3.fromRGB(112, 82, 58), rnd()), Enum.Material.Ground end
	return c:Lerp(Color3.fromRGB(128, 110, 92), 0.35 + rnd() * 0.25), m
end

-- Slabs of floor tipped up on both sides of a line, as if something heavy went through it.
-- `foot`: floor, looking the way the blow went.
function Scars.slab(at: Vector3, away: Vector3, size: number, tip: number)
	local c, m, y = Scars.ground(at)
	local thick = size * (0.28 + rnd() * 0.14)
	local p = Grand.part(V(size * (0.9 + rnd() * 0.5), thick, size * (0.7 + rnd() * 0.4)), torn(c, m))
	local base = CFrame.lookAt(V(at.X, y, at.Z), V(at.X, y, at.Z) + away) * CFrame.Angles(0, (rnd() - 0.5) * 0.7, 0)
	local up = base * CFrame.Angles(tip * (0.8 + rnd() * 0.4), 0, (rnd() - 0.5) * 0.4) * CFrame.new(0, thick * 0.1, 0)
	local down = base * CFrame.new(0, -size, 0)
	p.CFrame, p.Parent = down, folder
	Tempo.run(0.09, function(k) p.CFrame = down:Lerp(up, 1 - (1 - k) ^ 3) end)
	keep(p)
end
-- A chunk thrown along `v`; it bounces twice and stays where it stops.
function Scars.chunk(at: Vector3, v: Vector3, size: number)
	local c, m, y = Scars.ground(at)
	local p = Grand.part(V(size, size * (0.6 + rnd() * 0.3), size * (0.7 + rnd() * 0.4)), torn(c, m))
	local pos, spin, turn = at, V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5) * 24, CFrame.Angles(rnd() * 6, rnd() * 6, 0)
	p.CFrame, p.Parent = CFrame.new(pos) * turn, folder
	local rest = y + size * 0.25
	Tempo.run(1.5, function(_, dt)
		if v.Magnitude < 0.5 and pos.Y <= rest + 0.05 then return end
		v -= V(0, 130 * dt, 0)
		pos += v * dt
		if pos.Y < rest then
			pos = V(pos.X, rest, pos.Z)
			v = if v.Y < -12 then V(v.X * 0.55, -v.Y * 0.34, v.Z * 0.55) else v * math.exp(-dt * 14) * V(1, 0, 1)
			spin *= if v.Y > 0 then 0.6 else math.exp(-dt * 14)
		end
		turn *= CFrame.Angles(spin.X * dt, spin.Y * dt, spin.Z * dt)
		p.CFrame = CFrame.new(pos) * turn
		-- A rock right in front of the lens would hide the fight.
		p.LocalTransparencyModifier = math.clamp((7 - (workspace.CurrentCamera.CFrame.Position - pos).Magnitude) / 3, 0, 1)
	end, function() p.LocalTransparencyModifier = 0 end)
	keep(p)
end
-- Jagged dark lines in the floor, from `foot` forwards inside `wide` degrees.
function Scars.crack(foot: CFrame, long: number, arms: number, wide: number)
	for i = 1, arms do
		local a = math.rad(wide) * ((i - 0.5) / arms - 0.5 + (rnd() - 0.5) * 0.12)
		local from = (foot * CFrame.Angles(0, a, 0)).Position
		local n = 3
		for j = 1, n do
			local to = (foot * CFrame.Angles(0, a + (rnd() - 0.5) * 0.35, 0) * CFrame.new(0, 0, -long * j / n * (0.8 + rnd() * 0.3))).Position
			local _, _, y = Scars.ground(to)
			local mid, size = (from + to) / 2, (to - from).Magnitude
			local p = Grand.part(V(0.42 * (1 - (j - 1) / n) + 0.08, 0.06, size + 0.2), Color3.fromRGB(58, 44, 36), Enum.Material.Ground)
			p.CFrame = CFrame.lookAt(V(mid.X, y + 0.03, mid.Z), V(to.X, y + 0.03, to.Z))
			p.Parent = folder
			keep(p)
			from = to
		end
	end
end
-- Ground pressed flat and swept one way: a long pale streak of its own colour.
function Scars.swept(foot: CFrame, long: number, wide: number)
	for i = 1, 3 do
		local at = (foot * CFrame.new((i - 2) * wide * 0.34, 0, -long * (0.45 + rnd() * 0.12))).Position
		local c, m, y = Scars.ground(at)
		local p = Grand.part(V(wide * (0.24 + rnd() * 0.1), 0.05, long * (0.7 + rnd() * 0.3)), c:Lerp(Color3.fromRGB(196, 186, 150), 0.34), if GRASS[m] then Enum.Material.Ground else m)
		p.CFrame = CFrame.new(V(at.X, y + 0.02, at.Z)) * foot.Rotation * CFrame.Angles(0, (rnd() - 0.5) * 0.12, 0)
		p.Transparency, p.Parent = 0.35, folder
		keep(p)
	end
end
function Scars.rubble(at: Vector3, dir: Vector3, n: number, speed: number, big: number)
	for _ = 1, Quality.n(n) do
		local side = V(rnd() - 0.5, 0, rnd() - 0.5) * 1.3
		local go = (dir + side).Unit * speed * (0.5 + rnd() * 0.7)
		Scars.chunk(at + side * 2 + V(0, 0.5, 0), go + V(0, speed * (0.35 + rnd() * 0.6), 0), big * (0.35 + rnd() ^ 2 * 0.9))
	end
end
return Scars
