--!strict
-- The builder every piece of lobby scenery uses. Pieces are placed in a frame that looks outward from
-- the plaza: x to the right, y up from the floor, o outward. Boxes and pillars stand on y; balls and
-- eggs are centred on it. `d` is the detail tier: 1 always drawn, 2 left out on weak phones, 3 only
-- where there is room to spare. Only tier 1 can be walked into, unless `solid` says otherwise.
local RunService = game:GetService("RunService")
local Kit = {}
Kit.__index = Kit
local M = Enum.Material

export type Opts = { rx: number?, ry: number?, rz: number?, t: number?, d: number?, solid: boolean?, shadow: boolean?, shine: number?, name: string? }
type Move = { at: Vector3, fn: (number) -> () }

function Kit.new(name: string, detail: number)
	local f = Instance.new("Folder")
	f.Name = name
	return setmetatable({ folder = f, detail = detail, moves = {} :: { Move }, lights = 0, count = 0, tiers = { {}, {}, {} } :: { { Part } }, breathe = nil :: (() -> ())?, zoom = 1, pivot = Vector3.zero }, Kit)
end
export type Kit = typeof(Kit.new("", 1))

local NONE: Opts = {}
-- Where a frame ends up while everything is being drawn `zoom` times its size around `pivot`.
function Kit.grown(k: Kit, cf: CFrame): CFrame
	return cf + (cf.Position - k.pivot) * (k.zoom - 1)
end
function Kit.put(k: Kit, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, opts: Opts?, class: string?): Part
	local o = opts or NONE
	local tier = o.d or 1
	if k.zoom ~= 1 then size, cf = size * k.zoom, Kit.grown(k, cf) end
	local p = Instance.new((class or "Part") :: any) :: Part
	p.Anchored, p.CanTouch, p.CanQuery = true, false, false
	local solid = if o.solid ~= nil then o.solid else tier == 1
	p.CanCollide = solid
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	-- Neon shines well beyond the colour it is given; this keeps orange from turning yellow.
	if material == M.Neon then color = color:Lerp(Color3.new(), 0.28) end
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material
	p.CastShadow = if o.shadow ~= nil then o.shadow else tier == 1 and material ~= M.Neon and math.max(size.X, size.Y, size.Z) > 5
	if o.t then p.Transparency = o.t end
	if o.shine then p.Reflectance = o.shine end
	if o.name then p.Name = o.name end
	if tier <= k.detail then
		p.Parent = k.folder
		table.insert(k.tiers[tier], p)
		k.count += 1
		-- Built a little at a time, so a phone never freezes.
		if k.breathe and k.count % 40 == 0 then k.breathe() end
	end
	return p
end
local function turned(cf: CFrame, o: Opts?): CFrame
	if not o or not (o.rx or o.ry or o.rz) then return cf end
	return cf * CFrame.Angles(0, o.ry or 0, 0) * CFrame.Angles(o.rx or 0, 0, 0) * CFrame.Angles(0, 0, o.rz or 0)
end
function Kit.box(k: Kit, f: CFrame, x: number, y: number, o: number, w: number, h: number, l: number, color: Color3, material: Enum.Material, opts: Opts?): Part
	return Kit.put(k, Vector3.new(w, h, l), turned(f * CFrame.new(x, y + h / 2, -o), opts), color, material, opts)
end
-- The slope of a wedge rises outward; turn it with ry.
function Kit.wedge(k: Kit, f: CFrame, x: number, y: number, o: number, w: number, h: number, l: number, color: Color3, material: Enum.Material, opts: Opts?): Part
	return Kit.put(k, Vector3.new(w, h, l), turned(f * CFrame.new(x, y + h / 2, -o), opts) * CFrame.Angles(0, math.pi, 0), color, material, opts, "WedgePart")
end
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)
function Kit.pillar(k: Kit, f: CFrame, x: number, y: number, o: number, r: number, h: number, color: Color3, material: Enum.Material, opts: Opts?): Part
	local p = Kit.put(k, Vector3.new(h, r * 2, r * 2), turned(f * CFrame.new(x, y + h / 2, -o), opts) * UPRIGHT, color, material, opts)
	p.Shape = Enum.PartType.Cylinder
	return p
end
function Kit.ball(k: Kit, f: CFrame, x: number, y: number, o: number, r: number, color: Color3, material: Enum.Material, opts: Opts?): Part
	local p = Kit.put(k, Vector3.one * r * 2, turned(f * CFrame.new(x, y, -o), opts), color, material, opts)
	p.Shape = Enum.PartType.Ball
	return p
end
-- A ball stretched to any size.
function Kit.egg(k: Kit, f: CFrame, x: number, y: number, o: number, w: number, h: number, l: number, color: Color3, material: Enum.Material, opts: Opts?): Part
	local p = Kit.put(k, Vector3.new(w, h, l), turned(f * CFrame.new(x, y, -o), opts), color, material, opts)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end
-- A bar from one point to another (in the frame: x, y, outward).
function Kit.bar(k: Kit, f: CFrame, a: Vector3, b: Vector3, w: number, h: number, color: Color3, material: Enum.Material, opts: Opts?): Part
	local p, q = (f * CFrame.new(a.X, a.Y, -a.Z)).Position, (f * CFrame.new(b.X, b.Y, -b.Z)).Position
	local dir = q - p
	local up = if math.abs(dir.Unit.Y) > 0.95 then f.LookVector else Vector3.yAxis
	return Kit.put(k, Vector3.new(w, h, dir.Magnitude + w * 0.25), CFrame.lookAt((p + q) / 2, q, up), color, material, opts)
end
-- Bars along a curve, thinning from w0 to w1. `point(t)` runs from 0 to 1.
function Kit.curve(k: Kit, f: CFrame, n: number, point: (number) -> Vector3, w0: number, w1: number, color: Color3, material: Enum.Material, opts: Opts?)
	local last = point(0)
	for i = 1, n do
		local now = point(i / n)
		local w = w0 + (w1 - w0) * (i - 0.5) / n
		Kit.bar(k, f, last, now, w, w, color, material, opts)
		last = now
	end
end
-- A ring of `n` blocks around a point, standing up (facing outward) or lying flat.
function Kit.ring(k: Kit, f: CFrame, x: number, y: number, o: number, r: number, n: number, w: number, l: number, color: Color3, material: Enum.Material, opts: Opts?, flat: boolean?, from: number?, to: number?)
	local a0, a1 = from or 0, to or math.pi * 2
	local step = (a1 - a0) / n
	local long = 2 * (r + w / 2) * math.tan(step / 2)
	for i = 1, n do
		local a = a0 + (i - 0.5) * step
		local spot = f * CFrame.new(x, y, -o)
		if flat then
			Kit.put(k, Vector3.new(long, l, w), spot * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -r), color, material, opts)
		else
			Kit.put(k, Vector3.new(w, long, l), spot * CFrame.Angles(0, 0, a) * CFrame.new(r, 0, 0), color, material, opts)
		end
	end
end
-- A swept roof with its ridge across the frame: steep above, flatter below, tips turned up.
function Kit.roof(k: Kit, f: CFrame, x: number, y: number, o: number, w: number, l: number, h: number, tile: Color3, trim: Color3, material: Enum.Material?)
	local mat = material or M.Slate
	for s = -1, 1, 2 do
		local function slab(y0: number, z0: number, y1: number, z1: number, wide: number)
			local a, b = Vector3.new(0, y + y0, o + s * z0), Vector3.new(0, y + y1, o + s * z1)
			local p = Kit.bar(k, f * CFrame.new(x, 0, 0), a, b, wide, 0.9, tile, mat)
			p.Size = Vector3.new(wide, 0.9, (b - a).Magnitude + 0.5)
		end
		slab(h * 0.34, l * 0.3, h, 0, w * 0.9)
		slab(0, l * 0.56, h * 0.36, l * 0.28, w)
		Kit.box(k, f, x, y - 0.55, o + s * l * 0.56, w + 0.6, 0.8, 0.8, trim, M.Metal, { solid = false })
		for t = -1, 1, 2 do
			Kit.bar(k, f, Vector3.new(x + t * w * 0.47, y - 0.2, o + s * l * 0.54), Vector3.new(x + t * (w * 0.5 + 2), y + 2.2, o + s * (l * 0.56 + 2)), 0.9, 0.9, trim, M.Metal, { solid = false })
		end
	end
	Kit.box(k, f, x, y + h - 0.2, o, w * 0.94, 1.3, 1.5, trim, M.Metal, { solid = false })
	for t = -1, 1, 2 do Kit.box(k, f, x + t * w * 0.46, y + h + 0.4, o, 1.3, 2.6, 1.6, trim, M.Metal, { rz = -t * 0.35, solid = false }) end
end
-- A leafy tree: a bent trunk and a few round crowns.
function Kit.tree(k: Kit, f: CFrame, x: number, y: number, o: number, h: number, leaf: Color3, light: Color3, seed: number)
	local rng = Random.new(seed)
	local bend = rng:NextNumber(-0.16, 0.16) * h
	Kit.bar(k, f, Vector3.new(x, y - 1, o), Vector3.new(x + bend * 0.5, y + h * 0.5, o), h * 0.12, h * 0.12, Color3.fromRGB(104, 74, 56), M.Wood)
	Kit.bar(k, f, Vector3.new(x + bend * 0.5, y + h * 0.48, o), Vector3.new(x + bend, y + h * 0.9, o + bend * 0.4), h * 0.09, h * 0.09, Color3.fromRGB(104, 74, 56), M.Wood, { solid = false })
	for i = 1, 5 do
		local a = i * 1.257 + rng:NextNumber()
		local r = h * rng:NextNumber(0.36, 0.5)
		local reach = if i == 5 then 0 else h * 0.26
		Kit.egg(k, f, x + bend + math.cos(a) * reach, y + h * (if i == 5 then 1.18 else rng:NextNumber(0.84, 0.98)), o + bend * 0.4 + math.sin(a) * reach, r * 1.25, r * 0.9, r * 1.25, leaf:Lerp(light, rng:NextNumber(0, if i == 5 then 1 else 0.6)), M.SmoothPlastic, { solid = false, d = if i > 3 and i < 5 then 2 else 1 })
	end
end

-- Lights are few and never cast shadows.
function Kit.light(k: Kit, p: BasePart, color: Color3, range: number, bright: number)
	if k.lights >= (if k.detail >= 3 then 22 elseif k.detail == 2 then 12 else 5) then return end
	k.lights += 1
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
	l.Parent = p
end
export type Puff = { texture: string?, a: Color3, b: Color3, size: number, rate: number, life: number, speed: number, glow: number?, clear: number?, spread: number?, pull: Vector3?, down: boolean? }
function Kit.puff(k: Kit, p: BasePart, o: Puff): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color = "rbxasset://textures/particles/" .. (o.texture or "smoke_main.dds"), ColorSequence.new(o.a, o.b)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.size * 0.4), NumberSequenceKeypoint.new(1, o.size) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, o.clear or 0.4), NumberSequenceKeypoint.new(1, 1) })
	e.Rate = o.rate * (if k.detail >= 3 then 1 elseif k.detail == 2 then 0.6 else 0.3)
	e.Lifetime, e.Speed, e.LightEmission = NumberRange.new(o.life * 0.7, o.life), NumberRange.new(o.speed * 0.6, o.speed), o.glow or 0
	e.SpreadAngle, e.Rotation = Vector2.new(o.spread or 12, o.spread or 12), NumberRange.new(0, 360)
	e.EmissionDirection = if o.down then Enum.NormalId.Bottom else Enum.NormalId.Top
	if o.pull then e.Acceleration = o.pull end
	e.Parent = p
	return e
end
function Kit.flame(k: Kit, f: CFrame, x: number, y: number, o: number, size: number, hot: Color3?, cold: Color3?)
	local host = Kit.box(k, f, x, y, o, size * 0.5, 0.2, size * 0.5, hot or Color3.fromRGB(255, 170, 60), M.Neon, { solid = false })
	Kit.puff(k, host, { texture = "fire_main.dds", a = hot or Color3.fromRGB(255, 190, 90), b = cold or Color3.fromRGB(232, 70, 24), size = size * 0.9, rate = 16, life = 0.9, speed = size * 1.4, glow = 0.9, clear = 0.15, spread = 8 })
	-- A solid heart, so the flame still reads when particles are few.
	for i, s in { 1, 0.62 } do
		local tongue = Kit.egg(k, f, x, y + size * 0.55 * s, o, size * 0.55 * s, size * 1.15 * s, size * 0.55 * s, if i == 1 then cold or Color3.fromRGB(255, 118, 36) else hot or Color3.fromRGB(255, 214, 120), M.Neon, { solid = false, t = if i == 1 then 0.35 else 0, d = i })
		local base = tongue.CFrame
		Kit.move(k, base.Position, function(t) tongue.CFrame = base * CFrame.new(math.sin(t * 9 + x) * size * 0.04, math.sin(t * 13 + o) * size * 0.06, 0) end)
	end
end
-- Words standing in the world, seen from close by.
function Kit.sign(_k: Kit, at: BasePart, text: string, tint: Color3, size: number, far: number, lift: number?): TextLabel
	local g = Instance.new("BillboardGui")
	g.Size, g.MaxDistance, g.LightInfluence = UDim2.fromScale(size * 6, size), far, 0
	g.StudsOffsetWorldSpace = Vector3.new(0, lift or 0, 0)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Size = 1, UDim2.fromScale(1, 1)
	l.Font, l.TextScaled, l.Text, l.TextColor3 = Enum.Font.GothamBlack, true, text, tint
	l.TextStrokeColor3, l.TextStrokeTransparency = Color3.fromRGB(24, 18, 30), 0.35
	l.Parent = g
	g.Parent = at
	return l
end
-- Words painted on both broad sides of a board.
function Kit.board(p: BasePart, text: string, tint: Color3)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 30, 0, 260
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency, l.AnchorPoint, l.Position, l.Size = 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.92, 0.86)
		l.Font, l.TextScaled, l.Text, l.TextColor3 = Enum.Font.GothamBlack, true, text, tint
		l.Parent = g
		g.Parent = p
	end
end
-- An invisible point to hang signs and particles on.
function Kit.spot(k: Kit, f: CFrame, x: number, y: number, o: number, w: number?): Part
	return Kit.put(k, Vector3.new(w or 1, 0.4, w or 1), f * CFrame.new(x, y, -o), Color3.new(1, 1, 1), M.SmoothPlastic, { t = 1, solid = false, shadow = false })
end

-- Takes the finer detail away again, for a device that turns out to be slower than it looked.
function Kit.lower(k: Kit, detail: number)
	for tier = detail + 1, 3 do
		for _, p in k.tiers[tier] do p:Destroy() end
		table.clear(k.tiers[tier])
	end
	k.detail = math.min(k.detail, detail)
end

-- Something that moves. It only does so while the camera is near.
function Kit.move(k: Kit, at: Vector3, fn: (number) -> ()) table.insert(k.moves, { at = at, fn = fn }) end
function Kit.run(k: Kit)
	local tick = 0
	local con: RBXScriptConnection
	con = RunService.Heartbeat:Connect(function()
		if not k.folder.Parent then return end
		tick += 1
		local eye, now = (workspace.CurrentCamera :: Camera).CFrame.Position, os.clock()
		for i, m in k.moves do
			local far = (m.at - eye).Magnitude
			-- Every frame near by, every third frame at a distance, not at all far away.
			if far < 70 or (far < 260 and (tick + i) % 3 == 0) then m.fn(now) end
		end
	end)
	k.folder.Destroying:Connect(function() con:Disconnect() end)
end
return Kit
