--!strict
-- A chapter as its player sees and feels it: the sky, platforms that move or crumble, wind, updrafts,
-- rising water, whatever follows you, the goal, and the cart or glider. Everything is worked out from the
-- chapter's own table and its clock with the same functions the server uses (shared/story/Stage).
-- Your own body is moved here, by your own machine; the server checks the result.
--   Play.open(info, chapter)   Play.message(kind, info)   Play.clear()   Play.stage() -> what the screens may ask
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Net = require(Shared.api.Net)
local Course = require(Shared.story.Course)
local Ride = require(Shared.story.Ride)
local Stage = require(Shared.story.Stage)
local Client = script.Parent.Parent
local Creature = require(script.Parent.Creature)
local Bodies = require(script.Parent.Bodies)
local Cast = require(script.Parent.Cast)
local Devices = require(script.Parent.Devices)
local Draw = require(script.Parent.Draw)
local FightClient = require(Client.common.FightClient)
local Director = require(Client.fx.Director)
local Fx = require(Client.fx.Fx)
local MoveFx = require(Client.fx.MoveFx)
local Quality = require(Client.fx.Quality)
local Scene = require(Client.fx.Scene)
local Sfx = require(Client.fx.Sfx)
local Show = require(Client.fx.Show)
local Play = {}
local C = Color3.fromRGB
local FEET = 3 -- a character's middle above its feet
local GOLD = C(255, 214, 120)

local now: any = nil -- the running chapter: { chapter, course, origin, t, step, phase, ... }
local folder: Folder? = nil

---------------------------------------------------------------- The sky, by the chapter's `sky`
local SKY: { [string]: any } = {
	day = {},
	evening = { clock = 17.4, bright = 2.2, ambient = C(120, 100, 104), outdoor = C(150, 124, 118), haze = 1.8, air = C(255, 206, 160), decay = C(200, 120, 90), tint = C(255, 240, 222) },
	dusk = { clock = 18.1, bright = 1.6, expose = 0.05, ambient = C(100, 92, 118), outdoor = C(120, 108, 142), haze = 2, air = C(224, 160, 170), decay = C(110, 84, 140), tint = C(250, 234, 244) },
	night = { clock = 0.5, bright = 1.4, expose = 0.35, ambient = C(88, 96, 130), outdoor = C(92, 104, 146), haze = 1, air = C(110, 130, 180), decay = C(40, 50, 90), tint = C(226, 234, 255) },
	storm = { clock = 15, bright = 1.1, expose = 0.1, ambient = C(104, 110, 126), outdoor = C(112, 120, 138), density = 0.42, haze = 3, glare = 0, air = C(150, 160, 178), decay = C(80, 88, 106), tint = C(232, 240, 252), sat = -0.12 },
	cave = { clock = 0, bright = 0.6, expose = 0.4, ambient = C(118, 106, 98), outdoor = C(96, 88, 84), density = 0.35, haze = 0.6, glare = 0, air = C(90, 78, 70), decay = C(50, 42, 38), tint = C(255, 240, 224) },
	deep = { clock = 12, bright = 1.2, expose = 0.1, ambient = C(84, 122, 142), outdoor = C(86, 130, 152), density = 0.45, haze = 2.4, glare = 0, air = C(96, 160, 186), decay = C(40, 90, 120), tint = C(220, 246, 255) },
	high = { clock = 11, bright = 2.4, ambient = C(126, 128, 142), outdoor = C(150, 158, 178), density = 0.24, haze = 1.6, glare = 0.4, air = C(214, 232, 250), decay = C(160, 190, 224) },
	ash = { clock = 16.6, bright = 1.5, ambient = C(122, 98, 92), outdoor = C(140, 104, 92), density = 0.42, haze = 3, glare = 0, air = C(214, 140, 104), decay = C(120, 66, 52), tint = C(255, 232, 214) },
	hush = { clock = 14, bright = 1.3, ambient = C(120, 122, 128), outdoor = C(126, 128, 136), density = 0.44, haze = 2.8, glare = 0, air = C(170, 172, 180), decay = C(110, 112, 122), tint = C(240, 242, 248), sat = -0.75 },
}
Play.SKY = SKY
local function sky(name: string?, sat: number?)
	local s = table.clone(SKY[name or "day"] or SKY.day)
	if name and not SKY[name] then warn("no sky called", name) end
	s.sat = sat or s.sat
	Scene.light(s)
end

---------------------------------------------------------------- Small helpers
local function home(): Folder
	if not folder or not folder.Parent then
		local f = Instance.new("Folder")
		f.Name, f.Parent = "StoryPlay", workspace
		folder = f
	end
	return folder :: Folder
end
local function part(color: Color3, material: Enum.Material, clear: number, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Shape = shape or Enum.PartType.Block
	p.Color, p.Material, p.Transparency = color, material, clear
	p.Parent = home()
	return p
end
local UP = CFrame.Angles(0, 0, math.pi / 2) -- lays a cylinder's axis upright
local function info(): any return FightClient.info() end
local function rootOf(id: number?): BasePart?
	local i = info()
	local f = i and id and i.fighters[id]
	return if f and f.model and f.model.Parent then f.model:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end
Play.rootOf = rootOf
local function dead(id: number): boolean
	local i = info()
	local s = i and i.states[id]
	return s ~= nil and s.state == "dead"
end
local function feet(id: number?): Vector3?
	local r = rootOf(id)
	return if r and now then r.Position - now.origin - Vector3.new(0, FEET, 0) else nil
end
local function weather(): (any, any)
	if not now or not now.step then return nil, nil end
	return Stage.weather(now.step, now.phase)
end
local function drop(name: string)
	for _, p in now.marks[name] or {} do p:Destroy() end
	now.marks[name] = nil
end

---------------------------------------------------------------- Platforms
type Block = { part: BasePart, base: CFrame, from: Vector3, clear: number, solid: any, i: number, shown: boolean?, at: Vector3 }
local function platforms(place: Instance)
	local solids = place:WaitForChild("Solids", 20)
	if not solids or not now then return end
	local list: { Block } = {}
	for i, s in now.chapter.solids or {} do
		if not (s.move or s.crumble or s.id) then continue end
		local p = solids:FindFirstChild(tostring(i)) :: BasePart?
		if p then table.insert(list, { part = p, base = p.CFrame, from = Vector3.new(s.x, s.y, s.z), clear = if s.off then s.clear or 0 else p.Transparency, solid = s, i = i, shown = nil, at = Vector3.new(s.x, s.y, s.z) }) end
	end
	now.blocks = list
end
local function move(dt: number)
	local course, t = now.course, now.t
	for _, b in now.blocks do
		local at, there = course:at(b.i, t)
		local v = Vector3.new(at.x, at.y, at.z)
		local shake = Vector3.zero
		local broken = course.broken[b.i]
		if b.solid.crumble and broken and t < broken + b.solid.crumble then shake = Vector3.new(math.sin(t * 60) * 0.12, 0, math.cos(t * 53) * 0.12) end
		if b.solid.move or b.solid.crumble then b.part.CFrame = b.base + (v - b.from) + shake end
		b.at = v
		if b.shown ~= there then
			-- The first time it simply is as it is; later it comes and goes with a puff.
			if b.shown ~= nil then
				local where = now.origin + v
				MoveFx.sparks(CFrame.new(where) * CFrame.Angles(math.pi / 2, 0, 0), "Earth", 8, 14, 1)
				Sfx.play(if there then "StoneShotEnd" else "slam", where, 0.9, 0.7)
			end
			b.shown = there
			b.part.CanCollide = there and not b.solid.water
			b.part.CanQuery = b.part.CanCollide
		end
		local want = if there then b.clear else 1
		if b.part.Transparency ~= want then
			local k = dt * 5
			b.part.Transparency = if math.abs(want - b.part.Transparency) <= k then want else b.part.Transparency + math.sign(want - b.part.Transparency) * k
		end
	end
end

---------------------------------------------------------------- The cart and the glider
local function cart(look: string, up: boolean): Model
	local m = Instance.new("Model")
	m.Name = look
	local function p(name: string, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, material: Enum.Material, tilt: number?)
		local q = part(color, material, 0)
		q.Name, q.Size = name, Vector3.new(w, h, d)
		q:SetAttribute("At", CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(tilt or 0)))
		q.Parent = m
		return q
	end
	if up then
		for _, s in { -1, 1 } do
			p("Wing", s * 4.4, 5.4, 0.4, 8.6, 0.25, 4.4, C(226, 72, 52), Enum.Material.Fabric, s * 9)
			p("Tip", s * 8.8, 4.7, 1.2, 2, 0.2, 2.8, C(250, 226, 170), Enum.Material.Fabric, s * 9)
			p("Strut", s * 1.6, 4.2, 0, 0.2, 3, 0.2, C(120, 86, 58), Enum.Material.Wood, s * -34)
		end
		p("Keel", 0, 5.6, 1, 0.35, 0.35, 8, C(120, 86, 58), Enum.Material.Wood)
		p("Tail", 0, 5.8, 5, 4, 0.2, 2, C(250, 226, 170), Enum.Material.Fabric)
	else
		p("Floor", 0, -0.35, 0, 4.4, 0.5, 6, C(96, 72, 52), Enum.Material.WoodPlanks)
		for _, s in { -1, 1 } do
			p("Side", s * 2.2, 0.7, 0, 0.35, 2, 6, C(94, 96, 104), Enum.Material.Metal)
			p("End", 0, 0.7, s * 3, 4.6, 2, 0.35, C(94, 96, 104), Enum.Material.Metal)
			for _, z in { -1.9, 1.9 } do p("Wheel", s * 1.9, -0.9, z, 0.4, 1.2, 1.2, C(52, 52, 58), Enum.Material.Metal) end
		end
		p("Lamp", 0, 1.4, -3.3, 0.8, 0.8, 0.5, C(255, 214, 130), Enum.Material.Neon)
	end
	m.Parent = home()
	return m
end
local HAZARD, SAFE = C(255, 112, 52), C(120, 220, 255)
local function obstacles(st: any)
	local ride, route = st.ride, st.route
	local list = {}
	local function put(p: Part, s: number, side: number, up: number, w: number, h: number, d: number, turn: CFrame?)
		local at, dx, dz = Ride.place(route, { s = s, side = side, up = up, hop = 0 } :: any)
		local v = now.origin + Vector3.new(at.x, at.y, at.z)
		p.Size = Vector3.new(w, h, d)
		p.CFrame = CFrame.lookAt(v, v + Vector3.new(dx, 0, dz)) * (turn or CFrame.identity)
		table.insert(list, p)
	end
	now.divers = {}
	for _, o in ride.obstacles do
		local lo, hi = o.from or -ride.half, o.to or ride.half
		local mid, wide = (lo + hi) / 2, hi - lo + 2
		if o.kind == "beam" then
			put(part(C(120, 86, 58), Enum.Material.Wood, 0), o.s, mid, 4.6, wide, 1.8, 1.4)
			put(part(SAFE, Enum.Material.Neon, 0.1), o.s - 0.8, mid, 3.7, wide, 0.25, 0.2)
			for _, x in { lo - 1.4, hi + 1.4 } do put(part(C(96, 68, 48), Enum.Material.Wood, 0), o.s, x, 2.4, 0.9, 6, 0.9) end
		elseif o.kind == "gap" then
			put(part(C(16, 14, 18), Enum.Material.SmoothPlastic, 0), o.s, mid, 0.1, wide, 0.3, 5)
			for _, z in { -2.7, 2.7 } do put(part(SAFE, Enum.Material.Neon, 0.1), o.s + z, mid, 0.25, wide, 0.25, 0.3) end
		elseif o.kind == "ring" then
			for i = 0, 11 do
				local a = i / 12 * math.pi * 2
				local r = o.radius or 5
				put(part(GOLD, Enum.Material.Neon, 0.1), o.s, (o.from or 0) + math.sin(a) * r, (o.y or 0) + math.cos(a) * r + 2, 2 * math.pi * r / 12 + 0.3, 0.5, 0.5, CFrame.Angles(0, 0, -a))
			end
		elseif o.kind == "hawk" then
			local creature = Creature.new(Bodies.Hawk, home())
			table.insert(now.divers, { it = o, body = creature, side = mid })
		else
			put(part(C(110, 100, 92), Enum.Material.Rock, 0), o.s, mid, 1.4, wide, 4.6, 4, CFrame.Angles(0.2, 0.4, 0.15))
			put(part(HAZARD, Enum.Material.Neon, 0.3), o.s - 3, mid, 0.15, wide, 0.2, 0.4)
		end
	end
	now.marks.obstacles = list
end
-- Hawks hang above their spot and strike down as the riders pass.
local function divers(dt: number)
	local ride = now.step and now.step.ride
	for _, d in now.divers do
		local gap = d.it.s - (if now.rider then now.rider.s else 0)
		local k = math.clamp(1 - gap / 40, 0, 1)
		local up = 24 * (1 - k * k) + 2 + (if gap < -2 then math.min(24, (-gap - 2) * 1.6) else 0)
		local at, dx, dz = Ride.place(now.step.route, { s = d.it.s + (if gap < 0 then -gap * 0.4 else 0), side = d.side, up = (if ride and ride.up then 0 else 0) + up, hop = 0 } :: any)
		local v = now.origin + Vector3.new(at.x, at.y, at.z)
		d.body:step(CFrame.lookAt(v, v - Vector3.new(dx, 0, dz)), dt)
	end
end
local wantJump = false
local function myRide(dt: number, root: BasePart, hum: Humanoid)
	local st = now.step
	local b = now.rider
	if dead(info().you) or now.held > 0 then return end
	local _, dx, dz = Course.point(st.route, b.s)
	local go = hum.MoveDirection
	b.duck = false
	Ride.move(st.ride, b, go.X * -dz + go.Z * dx, go.X * dx + go.Z * dz, wantJump, dt)
	wantJump = false
	b.s = math.min(b.s, Course.length(st.route))
	local at
	at, dx, dz = Ride.place(st.route, b)
	local v = now.origin + Vector3.new(at.x, at.y + FEET, at.z)
	root.CFrame = CFrame.lookAt(v, v + Vector3.new(dx, 0, dz))
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
end
local function vehicles()
	local st = now.step
	for id, f in info().fighters do
		if f.team ~= 1 or f.what then continue end
		local root = rootOf(id)
		local m = now.carts[id]
		if not (st and st.ride) or not root or dead(id) then
			if m then m:Destroy(); now.carts[id] = nil end
			continue
		end
		if not m then
			m = cart(st.ride.look or "Cart", st.ride.up ~= nil); now.carts[id] = m
			-- Your own cart carries you, so that Roblox lets you jump.
			local deck = m:FindFirstChild("Floor") :: BasePart?
			if deck and id == info().you then deck.CanCollide = true end
		end
		local p = root.Position - now.origin
		local _, dx, dz = Stage.way(st.route, p.X, p.Y - FEET, p.Z)
		local v = root.Position - Vector3.new(0, FEET, 0)
		local lean = if id == info().you and now.rider then math.clamp((now.rider.side - (now.lean or 0)) * 0.4, -0.35, 0.35) else 0
		local cf = CFrame.lookAt(v, v + Vector3.new(dx, 0, dz)) * CFrame.Angles(0, 0, -lean)
		for _, q in m:GetChildren() do (q :: BasePart).CFrame = cf * (q:GetAttribute("At") :: CFrame) end
	end
	if now.rider then now.lean = (now.lean or 0) + (now.rider.side - (now.lean or 0)) * 0.12 end
end

---------------------------------------------------------------- What rises, what follows, where to go
local TIDE = {
	Fire = { C(255, 112, 40), Enum.Material.CrackedLava, 0 }, Water = { C(44, 128, 176), Enum.Material.Glass, 0.3 }, Earth = { C(150, 118, 78), Enum.Material.Sand, 0 }, Air = { C(236, 242, 250), Enum.Material.Snow, 0.15 },
} :: { [string]: any }
local function rising()
	local flood = weather()
	if not flood then
		if now.sea then now.sea:Destroy(); now.sea = nil end
		return
	end
	if not now.sea then
		local look = TIDE[now.chapter.temple or now.element] or TIDE.Water
		now.sea = part(look[1], look[2], look[3])
		now.sea.Size = Vector3.new(900, 6, 900)
	end
	local cam = workspace.CurrentCamera.CFrame.Position
	local y = Stage.tide(flood, now.flood, now.t)
	now.sea.CFrame = CFrame.new(math.floor(cam.X / 40) * 40, now.origin.Y + y - 3 + math.sin(now.t * 1.7) * 0.15, math.floor(cam.Z / 40) * 40)
end
local function follower(dt: number)
	local st = now.step
	if not st or not st.chase or not st.route then drop("chase"); return end
	if not now.marks.chase then
		local look = TIDE[now.chapter.temple or now.element] or TIDE.Water
		local list = {}
		for i = 1, 3 do
			local p = part(look[1], look[2], 0.05 + i * 0.12)
			p.Size = Vector3.new(70 - i * 8, 16 + i * 5, 7)
			table.insert(list, p)
		end
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(look[1], Color3.new(1, 1, 1))
		e.Size, e.Transparency = NumberSequence.new(8, 14), NumberSequence.new(0.3, 1)
		e.Rate, e.Lifetime, e.Speed = Quality.n(20), NumberRange.new(0.8, 1.4), NumberRange.new(8, 14)
		e.EmissionDirection, e.Parent = Enum.NormalId.Front, list[1]
		now.marks.chase = list
	end
	now.chase += st.chase.speed * dt
	local s = now.chase
	local at, dx, dz = Course.point(st.route, math.max(0, s))
	if s < 0 then at = { x = at.x + dx * s, y = at.y, z = at.z + dz * s } end
	local v = now.origin + Vector3.new(at.x, at.y, at.z)
	for i, p in now.marks.chase do p.CFrame = CFrame.lookAt(v, v + Vector3.new(dx, 0, dz)) * CFrame.new(math.sin(now.t * 2 + i) * 2, p.Size.Y / 2 - 5 + math.sin(now.t * 3 + i * 2), (i - 1) * 4) * CFrame.Angles(-0.25, 0, 0) end
end
local function goals()
	for _, name in { "goal", "spots", "lifts", "obstacles" } do drop(name) end
	for _, d in now.divers do d.body:destroy() end
	now.divers = {}
	local st = now.step
	if not st then return end
	local function ring(x: number, y: number, z: number, r: number, color: Color3, tall: number): { Part }
		local at = now.origin + Vector3.new(x, y, z)
		local a = part(color, Enum.Material.Neon, 0.55, Enum.PartType.Cylinder)
		a.Size, a.CFrame = Vector3.new(0.2, r * 2, r * 2), CFrame.new(at + Vector3.new(0, 0.15, 0)) * UP
		local b = part(color, Enum.Material.Neon, 0.82, Enum.PartType.Cylinder)
		b.Size, b.CFrame = Vector3.new(tall, r * 0.7, r * 0.7), CFrame.new(at + Vector3.new(0, tall / 2, 0)) * UP
		return { a, b }
	end
	if st.reach then
		local y = st.reach.y or now.course:floor(st.reach.x, st.reach.z, now.t, 1e3) or 0
		now.marks.goal = ring(st.reach.x, y, st.reach.z, st.reach.r, GOLD, 60)
	elseif st.hold then
		now.marks.goal = ring(st.hold.x, now.course:floor(st.hold.x, st.hold.z, now.t, 1e3) or 0, st.hold.z, st.hold.r, C(120, 200, 255), 1)
	elseif st.route and not st.ride then
		local e = st.route[#st.route]
		now.marks.goal = ring(e.x, e.y, e.z, 5, GOLD, 60)
	end
	if st.spots then
		local list = {}
		for _, s in st.spots do
			local p = part(C(150, 156, 170), Enum.Material.Neon, 0.6, Enum.PartType.Cylinder)
			p.Size, p.CFrame = Vector3.new(0.16, 5, 5), CFrame.new(now.origin + Vector3.new(s.x, s.y + 0.12, s.z)) * UP
			table.insert(list, p)
		end
		now.marks.spots = list
	end
	if st.lifts then
		local list = {}
		for _, l in st.lifts do
			local p = part(C(214, 236, 250), Enum.Material.Neon, 0.88, Enum.PartType.Cylinder)
			p.Size, p.CFrame = Vector3.new(l.to - l.from, l.r * 2, l.r * 2), CFrame.new(now.origin + Vector3.new(l.x, (l.from + l.to) / 2, l.z)) * UP
			local foot = part(C(214, 236, 250), Enum.Material.Neon, 1)
			foot.Size, foot.CFrame = Vector3.new(l.r * 1.4, 0.2, l.r * 1.4), CFrame.new(now.origin + Vector3.new(l.x, l.from + 0.5, l.z))
			local e = Instance.new("ParticleEmitter")
			e.Texture, e.Orientation = "rbxasset://textures/particles/SquareParticle.png", Enum.ParticleOrientation.VelocityParallel
			e.Color, e.Size, e.Transparency = ColorSequence.new(Color3.new(1, 1, 1)), NumberSequence.new(0.5), NumberSequence.new(0.5, 1)
			e.Rate, e.Speed = Quality.n(26), NumberRange.new(l.speed)
			e.Lifetime, e.EmissionDirection, e.Parent = NumberRange.new(math.min(3, (l.to - l.from) / l.speed)), Enum.NormalId.Top, foot
			table.insert(list, p); table.insert(list, foot)
		end
		now.marks.lifts = list
	end
	if st.ride then obstacles(st) end
end

---------------------------------------------------------------- Shots that a whirlwind bends
local shots: { [number]: { x: number, z: number, left: number } } = {}
Net.Events.OnClientEvent:Connect(function(batch)
	if not now or not now.step or not now.step.bend then return end
	for _, e in batch do
		if e.type == "shot" then shots[e.shot] = { x = e.dx, z = e.dz, left = 3 } end
	end
end)
local function bend(dt: number)
	local by = now.step and now.step.bend
	if not by then if next(shots) then table.clear(shots) end; return end
	local c, s = math.cos(by * dt), math.sin(by * dt)
	for id, h in shots do
		h.x, h.z, h.left = h.x * c - h.z * s, h.x * s + h.z * c, h.left - dt
		if h.left <= 0 then shots[id] = nil else Fx.turnShot(id, Vector3.new(h.x, 0, h.z)) end
	end
end

---------------------------------------------------------------- Whatever stands between the camera and the fight turns to glass
local glass: { [BasePart]: boolean } = {}
local looked = 0
local function clear(me: BasePart)
	if os.clock() - looked < 0.1 then return end
	looked = os.clock()
	local place = now.place
	local cam = workspace.CurrentCamera
	local seen: { [BasePart]: boolean } = {}
	if place and cam.CameraType == Enum.CameraType.Scriptable then
		for _, p in cam:GetPartsObscuringTarget({ me.Position }, { info().fighters[info().you].model }) do if p:IsDescendantOf(place) then seen[p :: BasePart] = true end end
		for _, p in workspace:GetPartBoundsInRadius(cam.CFrame.Position, 1.5) do if p:IsDescendantOf(place) then seen[p] = true end end
	end
	for p in glass do if not seen[p] then glass[p] = nil; p.LocalTransparencyModifier = 0 end end
	for p in seen do if not glass[p] then glass[p] = true; p.LocalTransparencyModifier = 0.75 end end
end

---------------------------------------------------------------- Open, listen, close
function Play.open(i: any, chapter: any)
	Play.clear()
	now = {
		chapter = chapter, origin = i.origin, element = i.element or "Fire", t = 0, step = nil, n = 0, phase = 1, flood = -1e3, chase = -1e3, held = 0, hold = 0,
		course = Course.new(chapter.solids or {}, if chapter.ground then function(x, z) return if math.max(math.abs(x), math.abs(z)) <= (chapter.reach or 52) + 8 then 0 else nil end else nil),
		blocks = {} :: { Block }, marks = {} :: { [string]: { Part } }, carts = {} :: { [number]: Model }, divers = {} :: { any }, rider = nil, sea = nil, colours = 0, place = nil,
	}
	local mine = now
	Draw.origin = i.origin
	Draw.where = function(id) return feet(id) end
	Cast.floor = function(x, z)
		if not now then return 0 end
		-- The storey you stand on, where there are several.
		local me = feet(if info() then info().you else nil)
		return now.course:floor(x, z, now.t, (if me then me.Y else 0) + 6) or now.course:floor(x, z, now.t, 1e3) or 0
	end
	if chapter.solids and #chapter.solids > 0 then i.floor = function(x: number, z: number, y: number): number return if now then now.course:floor(x, z, now.t, y) or -200 else 0 end end -- for fx/Show
	Devices.open(chapter.devices or {}, i.origin, rootOf)
	task.spawn(function()
		local place = workspace:WaitForChild("Place", 30)
		if now ~= mine or not place then return end
		now.place = place
		Cast.open(i.origin, place)
		platforms(place)
	end)
end
-- The light goes on after the ground is built, because building it resets the light.
function Play.light()
	if not now then return end
	sky(now.chapter.sky)
	-- How far from the middle the fight camera may go: inside the walls, or anywhere above open ground.
	Director.reach = if now.chapter.ground then (now.chapter.reach or 52) + 8 else 1e5
end

local ELEMENTS = { "Fire", "Water", "Earth", "Air" }
-- The way to a boss has been walked once it is in a later phase: nothing shines on top of it any more.
local function past()
	if now.phase > 1 and now.step and now.step.route and (now.step.boss or now.step.bosses) then drop("goal"); drop("spots") end
end
function Play.message(kind: string, m: any)
	if not now then return end
	if kind == "clock" then
		local lag = Players.LocalPlayer:GetNetworkPing() + 0.03
		local t = m.t + lag
		-- Small differences are taken up slowly, so no platform ever jumps under your feet.
		if math.abs(t - now.t) > 0.4 or now.t == 0 then now.t, now.drift = t, 0 else now.drift = t - now.t end
		if m.flood then now.flood = m.flood end
		if m.chase then now.chase = m.chase end
	elseif kind == "step" then
		now.n, now.step, now.phase, now.hold = m.n, now.chapter.steps[m.n], 1, 0
		now.surface = nil
		wantJump = false
		now.rider = if now.step.ride then Ride.new() else nil
		goals()
	elseif kind == "failed" then now.held = m.back or 3
	elseif kind == "bossbar" then
		if (m.i or 1) == 1 then now.phase = math.max(1, m.phase) end
		now.boss = if (m.i or 1) == 1 then m.id else now.boss
		past()
	elseif kind == "boss" then
		if m.id == now.boss and m.phase then now.phase = m.phase; past() end
	elseif kind == "solid" then now.course:set(m.id, m.on)
	elseif kind == "crumble" then now.course.broken[m.i] = m.t
	elseif kind == "safe" then
		local i = info()
		if i and m.id == i.you and now.marks.spots then
			for n, p in now.marks.spots do if n <= m.n then p.Color, p.Transparency = GOLD, 0.3 end end
			Sfx.play("click", nil, 1.5)
		end
	elseif kind == "hurt" then
		local r = rootOf(m.id)
		if r then
			Fx.number(r.Position, tostring(math.floor(m.damage + 0.5)), C(255, 120, 90), m.damage >= 12)
			if info() and m.id == info().you then Fx.kick(0.4); Sfx.play("punch", r.Position) end
		end
	elseif kind == "fell" then
		-- Nobody struck this blow, so the fight itself sends no word of it.
		local i = info()
		if i and i.fighters[m.id] and i.fighters[m.id].model then Show.event({ type = "ko", id = m.id, from = m.id }) end
	elseif kind == "bump" then
		local r = rootOf(m.id)
		if r then MoveFx.sparks(CFrame.new(r.Position) * CFrame.Angles(math.pi / 2, 0, 0), "Fire", 10, 26, 40); Sfx.play("slam", r.Position) end
	elseif kind == "ring" then
		local r = rootOf(m.id)
		if r then MoveFx.sparks(r.CFrame, "Fire", 10, 30, 60) end
		Sfx.play("count", nil, 1 + math.min(8, m.n) * 0.08)
	elseif kind == "colour" then
		now.colours += 1
		sky(now.chapter.sky, -0.75 + 0.2 * now.colours)
		for _, e in ELEMENTS do
			local p = if e == m.element and now.place then now.place:FindFirstChild("Stone" .. e, true) :: BasePart? else nil
			if p then
				local hue = p:GetAttribute("Hue")
				if typeof(hue) == "Color3" then p.Color = hue end
				MoveFx.wave(CFrame.new(now.origin + Vector3.new(0, 0.4, 0)), e, 2, 60, 5, 1)
				MoveFx.sparks(CFrame.new(p.Position) * CFrame.Angles(math.pi / 2, 0, 0), e, 20, 40, 60)
				Sfx.play(e .. "Gather", p.Position)
			end
		end
	end
end
-- What the words on screen need: the step's table, where the goal is, how much of a hold is done.
function Play.stage(): any return now end
function Play.toGoal(): number?
	if not now or not now.step then return nil end
	local me = feet(if info() then info().you else nil)
	local st = now.step
	local g: any = st.reach or (st.route and not st.ride and st.route[#st.route])
	if not me or not g then return nil end
	return math.sqrt((g.x - me.X) ^ 2 + (g.z - me.Z) ^ 2)
end
function Play.clear()
	if not now then return end
	for _, d in now.divers do d.body:destroy() end
	now = nil
	table.clear(shots)
	table.clear(glass)
	Devices.clear()
	Draw.clear()
	Cast.clear()
	if folder then folder:Destroy(); folder = nil end
end

---------------------------------------------------------------- Every frame
-- Your own body, just before Roblox moves it.
RunService.PreSimulation:Connect(function(dt)
	local i = info()
	if not now or not i or i.over then return end
	local id = i.you
	local root = rootOf(id)
	local hum = root and (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end
	local st = now.step
	if st and st.ride then if now.rider then myRide(dt, root, hum) end; return end
	if dead(id) then return end
	local at = root.Position - now.origin - Vector3.new(0, FEET, 0)
	local shift = Vector3.zero
	-- A ledge that moves takes you along.
	local _, on = now.course:floor(at.X, at.Z, now.t, at.Y + 0.5)
	local s = on and now.chapter.solids[on]
	if s and (s.move or s.crumble) and hum.FloorMaterial ~= Enum.Material.Air then
		if s.move then
			local a, b = now.course:at(on, now.t), now.course:at(on, now.t + dt)
			shift += Vector3.new(b.x - a.x, b.y - a.y, b.z - a.z)
		end
		now.course:tread(on, now.t)
	end
	local _, wind = weather()
	if wind then
		local x, z = wind(now.t, at.X, at.Z, now.phase)
		local to = at + Vector3.new(x * dt, 0, z * dt)
		local half = if now.chapter.ground then (now.chapter.reach or 52) + 4 else math.huge
		if not now.course:blocked(to.X, to.Z, now.t, at.Y) and math.abs(to.X) < half and math.abs(to.Z) < half then shift += Vector3.new(x * dt, 0, z * dt) end
	end
	if shift.Magnitude > 0 then root.CFrame += shift end
	for _, l in st and st.lifts or {} do
		if (at.X - l.x) ^ 2 + (at.Z - l.z) ^ 2 <= l.r ^ 2 and at.Y >= l.from - 1 and at.Y < l.to then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X, l.speed, v.Z)
			if hum.FloorMaterial ~= Enum.Material.Air then root.CFrame += Vector3.new(0, 0.3, 0) end
		end
	end
end)
UserInputService.JumpRequest:Connect(function() if now and now.rider then wantJump = true end end)
local function jumps(model: Model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then hum.StateChanged:Connect(function(_, state) if state == Enum.HumanoidStateType.Jumping then wantJump = true end end) end
end
Play.jumps = jumps
RunService:BindToRenderStep("Story", Enum.RenderPriority.Camera.Value - 5, function(dt: number)
	local i = info()
	if not now or not i then return end
	local add = dt + math.clamp(now.drift or 0, -dt * 0.2, dt * 0.2)
	now.drift = (now.drift or 0) - (add - dt)
	now.t += add
	now.held = math.max(0, now.held - dt)
	Cast.t = now.t
	local flood = weather()
	if flood ~= now.surface then now.surface = flood; if flood and now.flood < -900 then now.flood = flood.from or -1e3 end end
	if flood then now.flood = math.min(flood.to or 1e4, now.flood + (flood.rate or 0) * dt) end
	local st = now.step
	if st and st.hold then
		local up, inside = 0, 0
		for id, f in i.fighters do
			local p = if f.team == 1 and not f.what and not dead(id) then feet(id) else nil
			if p then
				up += 1
				if (p.X - st.hold.x) ^ 2 + (p.Z - st.hold.z) ^ 2 <= st.hold.r ^ 2 then inside += 1 end
			end
		end
		if up > 0 then now.hold = math.min(st.hold.time, now.hold + dt * inside / up) end
	end
	move(dt)
	rising()
	follower(dt)
	vehicles()
	divers(dt)
	bend(dt)
	Cast.step(dt, function(id) return i.fighters[id] ~= nil end)
	Draw.step(dt)
	Devices.step(dt, feet(i.you))
	local me = rootOf(i.you)
	if me then clear(me) end
end)
-- On a ride the view stays behind the cart, whatever attacks it.
RunService:BindToRenderStep("StoryRide", Enum.RenderPriority.Camera.Value + 2, function()
	local i = info()
	if not now or not i or not now.rider then return end
	local root = rootOf(i.you)
	if not root then return end
	local _, dx, dz = Course.point(now.step.route, now.rider.s + 6)
	local dir = Vector3.new(dx, 0, dz)
	now.view = if now.view then (now.view :: Vector3):Lerp(dir, 0.08) else dir
	local at = root.Position
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(at - (now.view :: Vector3) * 17 + Vector3.new(0, 8, 0), at + (now.view :: Vector3) * 14 + Vector3.new(0, 1, 0))
end)
return Play
