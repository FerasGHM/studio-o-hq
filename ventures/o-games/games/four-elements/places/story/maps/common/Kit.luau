--!strict
-- Builds a chapter's place. A map is a ModuleScript that returns
--   function(k: Kit.Kit, chapter: any) ... end
-- (k.element = the temple's element, or the player's own in the chapters around the temples)
-- and is named by the chapter: map = "Fire/AshRun" is places/story/maps/Fire/AshRun.luau.
-- Every position is in the chapter's own coordinates, the ones its solids, devices and enemies use:
-- x, z on the ground, y = the TOP of a block. Runs once, on the server.
local Kit = {}
local Palette = require(game:GetService("ReplicatedStorage").Shared.story.Palette) -- the names for `look`
Kit.PARTS = 1500 -- the most parts a place may have, so phones keep up

export type Kit = any
Kit.__index = Kit

function Kit.new(origin: Vector3, name: string, element: string): Kit
	local model = Instance.new("Model")
	model.Name = name
	return setmetatable({ origin = origin, model = model, element = element, parts = 0 }, Kit)
end
-- opts: turn (degrees about the vertical), tilt (degrees about x), roll (about z), solid = false for
-- things nobody can touch, color, clear (0 to 1), shape ("Ball" | "Cylinder" | "Wedge"), shade = false
function Kit.block(self: Kit, look: string, x: number, y: number, z: number, w: number, h: number, d: number, opts: any?): BasePart
	local o = opts or {}
	local kind = Palette[look]
	assert(kind, "no look called " .. look)
	local p: any = Instance.new(if o.shape == "Wedge" then "WedgePart" else "Part")
	if o.shape == "Ball" then p.Shape = Enum.PartType.Ball elseif o.shape == "Cylinder" then p.Shape = Enum.PartType.Cylinder end
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, o.solid ~= false, false, o.solid ~= false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material, p.Color = (Enum.Material :: any)[kind[1]], o.color or Color3.fromRGB(kind[2], kind[3], kind[4])
	p.Transparency = o.clear or kind[5] or 0
	p.CastShadow = o.shade ~= false and o.solid ~= false
	local cf = CFrame.new(self.origin + Vector3.new(x, y - h / 2, z)) * CFrame.Angles(math.rad(o.tilt or 0), math.rad(o.turn or 0), math.rad(o.roll or 0))
	if o.shape == "Cylinder" then
		-- Upright: w = across, h = height.
		p.Size, p.CFrame = Vector3.new(h, w, w), cf * CFrame.Angles(0, 0, math.pi / 2)
	else
		p.Size, p.CFrame = Vector3.new(w, h, d), cf
	end
	p.Parent = o.parent or self.model
	self.parts += 1
	return p
end
function Kit.pillar(self: Kit, look: string, x: number, y: number, z: number, across: number, height: number, opts: any?): BasePart
	local o = table.clone(opts or {})
	o.shape = "Cylinder"
	return self:block(look, x, y + height, z, across, height, across, o)
end
function Kit.ball(self: Kit, look: string, x: number, y: number, z: number, across: number, opts: any?): BasePart
	local o = table.clone(opts or {})
	o.shape = "Ball"
	return self:block(look, x, y + across / 2, z, across, across, across, o)
end
-- The same thing `n` times around a circle: fn(x, z, turn, i). turn faces the middle.
function Kit.around(_self: Kit, n: number, radius: number, fn: (number, number, number, number) -> (), from: number?)
	for i = 0, n - 1 do
		local a = math.rad(from or 0) + i / n * math.pi * 2
		fn(math.sin(a) * radius, math.cos(a) * radius, math.deg(a), i)
	end
end
function Kit.lamp(self: Kit, x: number, y: number, z: number, color: Color3?, range: number?): BasePart
	local c = color or Color3.fromRGB(255, 196, 120)
	local p = self:ball("glow", x, y, z, 1.4, { solid = false, color = c })
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = c, range or 18, 1.4
	l.Parent = p
	return p
end
-- A standing fire. size is its width in studs.
function Kit.fire(self: Kit, x: number, y: number, z: number, size: number): BasePart
	local p = self:block("ember", x, y + 0.2, z, size, 0.2, size, { solid = false, clear = 1 })
	local f = Instance.new("ParticleEmitter")
	f.Texture = "rbxasset://textures/particles/fire_main.dds"
	f.Color = ColorSequence.new(Color3.fromRGB(255, 214, 130), Color3.fromRGB(200, 50, 16))
	f.Size = NumberSequence.new(size * 0.7, 0)
	f.LightEmission, f.Rate, f.Lifetime, f.Speed = 0.8, 14, NumberRange.new(0.5, 1), NumberRange.new(size, size * 2)
	f.Parent = p
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 150, 70), size * 5, 1.2
	l.Parent = p
	return p
end
-- A temple gate: two posts and two beams, `w` wide and `h` high.
function Kit.gate(self: Kit, look: string, x: number, z: number, w: number, h: number, turn: number?, y: number?)
	local a, base = math.rad(turn or 0), y or 0
	local cx, cz = math.cos(a), -math.sin(a)
	for _, s in { -1, 1 } do self:pillar(look, x + cx * w / 2 * s, base, z + cz * w / 2 * s, 2.2, h) end
	self:block(look, x, base + h + 1.6, z, w + 8, 1.6, 3, { turn = turn })
	self:block(look, x, base + h - 2.4, z, w + 3, 1.2, 1.6, { turn = turn })
end
-- A distant peak: rough slabs, each smaller and turned. `cap` = look of the summit.
function Kit.peak(self: Kit, look: string, x: number, y: number, z: number, wide: number, height: number, cap: string?)
	local seed = x * 0.37 + z * 0.73
	for i = 0, 5 do
		local w = wide * (1 - i * 0.155)
		self:block(if cap and i >= 4 then cap else look, x + math.sin(seed + i) * wide * 0.05, y + height * (i + 1.3) / 6, z + math.cos(seed * 2 + i) * wide * 0.05, w, height / 6 * 1.6, w * 0.86, { turn = seed * 40 + i * 27, tilt = math.sin(seed + i * 2) * 5, roll = math.cos(seed + i * 3) * 5, solid = false })
	end
end
-- An invisible wall.
function Kit.wall(self: Kit, x: number, y: number, z: number, w: number, h: number, d: number, turn: number?)
	local p = self:block("stone", x, y, z, w, h, d, { turn = turn, clear = 1, shade = false })
	p.CanQuery = false
end

-- What lies around an arena floor (120 by 120, drawn by the client): ground out to `far`, and an invisible
-- wall at `edge` so nobody leaves it.
function Kit.court(self: Kit, look: string, far: number, edge: number?, y: number?)
	local top, wide = y or 0, far - 60
	for _, s in { -1, 1 } do
		self:block(look, s * (60 + wide / 2), top, 0, wide, 6, far * 2)
		self:block(look, 0, top, s * (60 + wide / 2), 120, 6, wide)
	end
	local e = edge or 57
	for _, s in { -1, 1 } do
		self:wall(s * (e + 1), 60, 0, 2, 64, e * 2 + 4)
		self:wall(0, 60, s * (e + 1), e * 2 + 4, 64, 2)
	end
end

-- Builds the chapter: its solids (in a folder called Solids, named by their number, so the runner can move
-- them), then whatever its map module adds.
function Kit.build(chapter: any, origin: Vector3, map: ((Kit, any) -> ())?, element: string?): Kit
	local k = Kit.new(origin, "Place", chapter.temple or element or "Fire")
	local solids = Instance.new("Folder")
	solids.Name, solids.Parent = "Solids", k.model
	for i, s in chapter.solids or {} do
		local p = k:block(s.look or "stone", s.x, s.y, s.z, s.w, s.h or 4, s.d, { turn = s.turn, parent = solids })
		p.Name = tostring(i)
		if s.water then p.CanCollide, p.CanQuery, p.CastShadow = false, false, false end
		if s.off then p.CanCollide, p.CanQuery, p.Transparency = false, false, 1 end
	end
	if map then map(k, chapter) end
	assert(k.parts <= Kit.PARTS, chapter.id .. " has " .. k.parts .. " parts, the most is " .. Kit.PARTS)
	return k
end
return Kit
