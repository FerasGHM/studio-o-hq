--!strict
-- Builds and moves a creature that is described as data: every boss, temple enemy and Guardian.
-- The front is -z, the ground is y = 0, sizes in studs:
--   return {
--     bones = { Head = { at = { 0, 8, -6 } }, Jaw = { at = { 0, 7, -9 }, on = "Head" } },   a bone turns about `at`
--     parts = {
--       { "basalt", 0, 6, 0, 6, 5, 12 },                      look, x, y, z of the middle, w, h, d
--       { "ember", 1, 9, -9, 1, 1, 0.5, on = "Head", shape = "Ball", turn = { 0, 20, 0 }, color = { 255, 90, 20 }, clear = 0.2, name = "Eye" },
--     },
--     poses = { rest = {}, show = { Head = { -20, 0, 0 } }, Dive = { Head = { 30, 0, 0, up = 2, on = -3 } }, open = {}, dead = {} },
--     sway = { Tail = { 0, 14, 0, every = 2.4 } },             swings to and fro all the time
--     walk = { LegL = { 28, 0, 0 }, LegR = { -28, 0, 0 } },    swings while it moves; stride = studs per swing
--     stride = 9, scale = 1, hover = 0,
--   }
-- A pose turns bones by degrees (x, y, z) and may lift them (up) or push them forward (on). Its name is the
-- attack's `pose` or `id`; without one, the mode: rest, show, open, shift, dead. "all" is the whole body.
local Palette = require(game:GetService("ReplicatedStorage").Shared.story.Palette)
local Creature = {}
Creature.__index = Creature
export type Creature = any

local function turned(v: { any }?): CFrame
	if not v then return CFrame.identity end
	return CFrame.Angles(math.rad(v[1] or 0), math.rad(v[2] or 0), math.rad(v[3] or 0))
end
local SHAPE = { Ball = Enum.PartType.Ball, Cylinder = Enum.PartType.Cylinder }

function Creature.new(data: any, parent: Instance): Creature
	local model = Instance.new("Model")
	model.Name = "Creature"
	local k = data.scale or 1
	local bones: { [string]: any } = { all = { at = Vector3.zero, now = CFrame.identity, to = CFrame.identity, world = CFrame.identity } }
	-- Parents first, whatever order they were written in.
	local order = { "all" }
	local function bone(name: string)
		if bones[name] then return end
		local b = data.bones and data.bones[name]
		assert(b, "a creature part names a missing bone " .. name)
		bone(b.on or "all")
		bones[name] = { at = Vector3.new(b.at[1], b.at[2], b.at[3]) * k, on = b.on or "all", now = CFrame.identity, to = CFrame.identity, world = CFrame.identity }
		table.insert(order, name)
	end
	for name in data.bones or {} do bone(name) end
	local parts, rels, owners, named = {}, {}, {}, {}
	for _, d in data.parts do
		local look = Palette[d[1]]
		assert(look, "no look called " .. d[1])
		local p: any = Instance.new(if d.shape == "Wedge" then "WedgePart" else "Part")
		if SHAPE[d.shape] then p.Shape = SHAPE[d.shape] end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Material = (Enum.Material :: any)[look[1]]
		p.Color = if d.color then Color3.fromRGB(d.color[1], d.color[2], d.color[3]) else Color3.fromRGB(look[2], look[3], look[4])
		p.Transparency = d.clear or look[5] or 0
		p.Size = Vector3.new(d[5], d[6], d[7]) * k
		p.Name = d.name or "Part"
		p.Parent = model
		if d.name then named[d.name] = p end
		bone(d.on or "all")
		local owner = bones[d.on or "all"]
		table.insert(parts, p)
		table.insert(owners, owner)
		table.insert(rels, CFrame.new(Vector3.new(d[2], d[3], d[4]) * k - owner.at) * turned(d.turn))
	end
	model.Parent = parent
	return setmetatable({ data = data, model = model, scale = k, bones = bones, order = order, parts = parts, rels = rels, owners = owners, named = named, cfs = table.create(#parts, CFrame.identity), t = math.random() * 9, walked = 0, going = 0, at = CFrame.identity, speed = 8, shown = "" }, Creature)
end
-- Takes a pose in about `time` seconds. Names tried in order.
function Creature.pose(self: Creature, names: { string? }, time: number?)
	local pose = nil
	for _, n in names do if n and self.data.poses and self.data.poses[n] then pose = self.data.poses[n]; self.shown = n; break end end
	self.speed = 3 / math.max(0.08, time or 0.4)
	for name, b in self.bones do
		local p = pose and pose[name]
		b.to = if p then CFrame.new(0, (p.up or 0) * self.scale, -(p.on or 0) * self.scale) * turned(p) else CFrame.identity
	end
end
-- Moves every part. cf = where its feet are and which way it looks.
function Creature.step(self: Creature, cf: CFrame, dt: number)
	local d = self.data
	local moved = (cf.Position - self.at.Position).Magnitude
	self.t += dt
	self.walked += math.min(moved, 6)
	self.going += ((if moved > 0.02 then 1 else 0) - self.going) * math.min(1, dt * 8)
	self.at = cf
	local k = 1 - math.exp(-self.speed * dt)
	local base = cf * CFrame.new(0, (d.hover or 0) * self.scale, 0)
	for _, name in self.order do
		local b = self.bones[name]
		b.now = b.now:Lerp(b.to, k)
		local move = b.now
		local s = d.sway and d.sway[name]
		if s then
			local w = math.sin(self.t * math.pi * 2 / (s.every or 2) + (s.late or 0))
			move *= CFrame.new(0, (s.up or 0) * w * self.scale, 0) * CFrame.Angles(math.rad((s[1] or 0) * w), math.rad((s[2] or 0) * w), math.rad((s[3] or 0) * w))
		end
		local g = d.walk and d.walk[name]
		if g and self.going > 0.02 then
			local w = math.sin(self.walked / (d.stride or 8) * math.pi * 2) * self.going
			move *= CFrame.Angles(math.rad((g[1] or 0) * w), math.rad((g[2] or 0) * w), math.rad((g[3] or 0) * w))
		end
		if b.on then
			local o = self.bones[b.on]
			b.world = o.world * CFrame.new(b.at - o.at) * move
		else b.world = base * move end
	end
	for i, o in self.owners do self.cfs[i] = o.world * self.rels[i] end
	workspace:BulkMoveTo(self.parts, self.cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
function Creature.destroy(self: Creature) self.model:Destroy() end
return Creature
