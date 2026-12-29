--!strict
-- Levers, plates, braziers and whatever else a chapter's players work: how each one looks, and what it
-- shows when it is on, struck, moved or carried. Owner: story framework (stream 9).
--   Devices.open(list, origin, where)   where(id) -> a fighter's root part, to show what it carries
--   Devices.message(kind, info)   Devices.step(dt, me)   Devices.clear()
local Client = script.Parent.Parent
local MoveFx = require(Client.fx.MoveFx)
local Sfx = require(Client.fx.Sfx)
local Palette = require(game:GetService("ReplicatedStorage").Shared.story.Palette)
local Devices = {}
type One = { d: any, model: Model, at: Vector3, to: Vector3, on: boolean, k: number, struck: number, parts: { any } }
local all: { [string]: One } = {}
local held: { [number]: Model } = {}
local folder: Folder? = nil
local origin = Vector3.zero
local whose: (number) -> BasePart? = function() return nil end
local NEAR = 26 -- studs at which the sign over a device shows
local GOLD, OFF = Color3.fromRGB(255, 214, 120), Color3.fromRGB(96, 98, 108)

-- One piece: look, x, y (middle), z, w, h, d and how it changes: { lit = colour when on, clear = clear when
-- off, turn = degrees about its own x (pitch), y or z when on, up = studs when on }
local function piece(o: One, look: string, x: number, y: number, z: number, w: number, h: number, d: number, more: any?): BasePart
	local m = more or {}
	local kind = Palette[look]
	local p: any = Instance.new("Part")
	if m.shape == "Ball" then p.Shape = Enum.PartType.Ball elseif m.shape == "Cylinder" then p.Shape = Enum.PartType.Cylinder end
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Material, p.Color, p.Transparency = (Enum.Material :: any)[kind[1]], m.color or Color3.fromRGB(kind[2], kind[3], kind[4]), kind[5] or 0
	local cf = CFrame.new(x, y, z) * CFrame.Angles(math.rad(m.tilt or 0), math.rad(m.face or 0), math.rad(m.roll or 0))
	if m.shape == "Cylinder" then
		p.Size = Vector3.new(h, w, w)
		if not m.wheel then cf *= CFrame.Angles(0, 0, math.pi / 2) end
	else p.Size = Vector3.new(w, h, d) end
	p.Parent = o.model
	table.insert(o.parts, { p = p, cf = cf, base = p.Color, clear = p.Transparency, more = m })
	return p
end
local CYL, BALL = "Cylinder", "Ball"
local BUILD: { [string]: (One) -> () } = {
	lever = function(o)
		piece(o, "stone", 0, 0.6, 0, 3, 1.2, 2.4)
		piece(o, "iron", 0, 2.6, 0, 0.5, 3.6, 0.5, { tilt = -28, pivot = 1, swing = 56 })
		piece(o, "ember", 0, 4.4, 0.9, 1.2, 1.2, 1.2, { shape = BALL, pivot = 1, swing = 56, color = OFF, lit = GOLD })
	end,
	wheel = function(o)
		piece(o, "stone", 0, 1, 0, 2.2, 2, 2.2)
		for i = 0, 3 do piece(o, "wood", 0, 3.4, -1.3, 0.5, 5, 0.5, { roll = i * 45, spin = 90 }) end
		piece(o, "iron", 0, 3.4, -1.3, 1.4, 0.8, 1.4, { shape = BALL, color = OFF, lit = GOLD })
	end,
	plate = function(o)
		local r = (o.d.radius or 3) * 2
		piece(o, "dark", 0, 0.1, 0, r + 1, 0.2, 0, { shape = CYL })
		piece(o, "slate", 0, 0.35, 0, r, 0.4, 0, { shape = CYL, up = -0.25, lit = GOLD, neon = true })
	end,
	brazier = function(o)
		piece(o, "iron", 0, 1.2, 0, 1, 2.4, 0, { shape = CYL })
		piece(o, "iron", 0, 2.8, 0, 4, 1, 0, { shape = CYL })
		local p = piece(o, "ember", 0, 3.3, 0, 3.2, 0.3, 0, { shape = CYL, color = Color3.fromRGB(60, 52, 52), lit = Color3.fromRGB(255, 150, 60), neon = true })
		local f = Instance.new("ParticleEmitter")
		f.Texture, f.Color = "rbxasset://textures/particles/fire_main.dds", ColorSequence.new(Color3.fromRGB(255, 214, 130), Color3.fromRGB(210, 60, 18))
		f.Size, f.LightEmission, f.Rate = NumberSequence.new(3, 0), 0.8, 16
		f.Lifetime, f.Speed, f.EmissionDirection = NumberRange.new(0.5, 0.9), NumberRange.new(5, 9), Enum.NormalId.Right
		f.Enabled, f.Parent = false, p
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Enabled, l.Parent = Color3.fromRGB(255, 160, 80), 24, false, p
	end,
	bell = function(o)
		for _, x in { -2.4, 2.4 } do piece(o, "dark", x, 3.5, 0, 0.6, 7, 0.6) end
		piece(o, "dark", 0, 7, 0, 6, 0.7, 0.8)
		piece(o, "gold", 0, 4.6, 0, 3, 3, 0, { shape = CYL, ring = 14, pivot = 7 })
		piece(o, "gold", 0, 6, 0, 3, 3, 3, { shape = BALL, ring = 14, pivot = 7, lit = GOLD })
	end,
	mirror = function(o)
		piece(o, "stone", 0, 0.5, 0, 3, 1, 0, { shape = CYL })
		piece(o, "gold", 0, 3.6, 0.1, 4.4, 5.4, 0.4, { state = true })
		piece(o, "glass", 0, 3.6, -0.15, 3.8, 4.8, 0.3, { state = true, lit = Color3.fromRGB(255, 244, 200), neon = true })
	end,
	post = function(o)
		piece(o, "stone", 0, 4, 0, 3, 8, 0, { shape = CYL })
		piece(o, "crystal", 0, 6.8, 0, 3.3, 0.6, 0, { shape = CYL, color = OFF, lit = Color3.fromRGB(150, 226, 255) })
	end,
	trough = function(o)
		piece(o, "stone", 0, 0.8, 0, 6, 1.6, 3)
		piece(o, "water", 0, 1.5, 0, 5.2, 0.4, 2.2, { off = 1 })
	end,
	lantern = function(o)
		piece(o, "dark", 0, 2.6, 0, 0.5, 5.2, 0.5)
		piece(o, "dark", 0, 6.7, 0, 2.4, 0.5, 2.4)
		piece(o, "glow", 0, 5.8, 0, 1.7, 1.8, 1.7, { color = OFF, lit = Color3.fromRGB(255, 220, 150) })
	end,
	scale = function(o)
		piece(o, "gold", 0, 2.5, 0, 0.8, 5, 0, { shape = CYL })
		piece(o, "gold", 0, 5, 0, 7, 0.4, 0.5, { state = "tip" })
		for _, x in { -3, 3 } do piece(o, "gold", x, 3.4, 0, 2.6, 0.3, 0, { shape = CYL, state = "tip" }) end
	end,
	chime = function(o)
		piece(o, "dark", 0, 6.4, 0, 5, 0.5, 0.7)
		for i = -2, 2 do piece(o, "iron", i * 0.95, 4.6 + math.abs(i) * 0.3, 0, 0.5, 3.4 - math.abs(i) * 0.6, 0, { shape = CYL, ring = 18, pivot = 6.4, lit = Color3.fromRGB(210, 240, 255) }) end
		for _, x in { -2.6, 2.6 } do piece(o, "dark", x, 3.2, 0, 0.4, 6.4, 0.4) end
	end,
	crystal = function(o)
		piece(o, "rock", 0, 0.5, 0, 3.4, 1, 3)
		for i = -1, 1 do piece(o, "crystal", i * 0.9, 2.8 - math.abs(i) * 0.7, 0, 1, 4.6 - math.abs(i) * 1.6, 1, { roll = -i * 16, face = 45, color = Color3.fromRGB(74, 96, 116), lit = Color3.fromRGB(150, 226, 255) }) end
	end,
	ball = function(o)
		local r = (o.d.radius or 2) * 2
		piece(o, "rock", 0, r / 2, 0, r, r, r, { shape = BALL, roll2 = true, lit = GOLD })
	end,
	none = function() end,
}
Devices.KINDS = BUILD

local function put(o: One, now: number)
	local base = CFrame.new(origin + o.at)
	local state = o.d.state
	local swingBy = if now < o.struck + 1.4 then math.sin((now - o.struck) * 11) * (1 - (now - o.struck) / 1.4) else 0
	for _, x in o.parts do
		local m = x.more
		local cf = x.cf
		if m.swing or m.ring then
			local a = math.rad(if m.swing then m.swing * o.k else m.ring * swingBy)
			local pin = CFrame.new(0, m.pivot or 0, 0)
			cf = pin * CFrame.Angles(a, 0, 0) * pin:Inverse() * cf
		end
		if m.spin then local pin = CFrame.new(0, 3.4, -1.3); cf = pin * CFrame.Angles(0, 0, math.rad(m.spin * o.k + swingBy * 6)) * pin:Inverse() * cf end
		if m.up then cf += Vector3.new(0, m.up * o.k, 0) end
		if m.roll2 then cf = CFrame.new(0, x.p.Size.Y / 2, 0) * CFrame.Angles(o.at.Z / math.max(1, x.p.Size.Y / 2), 0, -o.at.X / math.max(1, x.p.Size.Y / 2)) end
		if m.state == true and type(state) == "number" then cf = CFrame.Angles(0, math.rad(state), 0) * cf end
		if m.state == "tip" and type(state) == "number" then cf = CFrame.new(0, 5, 0) * CFrame.Angles(0, 0, math.rad(math.clamp(state, -20, 20))) * CFrame.new(0, -5, 0) * cf end
		x.p.CFrame = base * cf
	end
end
local function light(o: One)
	for _, x in o.parts do
		local m = x.more
		if m.lit then
			x.p.Color = x.base:Lerp(m.lit, o.k)
			if m.neon then x.p.Material = if o.k > 0.5 then Enum.Material.Neon else (Enum.Material :: any)[if x.p.Transparency > 0.3 then "Glass" else "Slate"] end
		end
		if m.off then x.p.Transparency = m.off + (x.clear - m.off) * o.k end
		for _, c in x.p:GetChildren() do if c:IsA("ParticleEmitter") or c:IsA("PointLight") then (c :: any).Enabled = o.on end end
	end
end

function Devices.open(list: { any }, at: Vector3, where: (number) -> BasePart?)
	Devices.clear()
	origin, whose = at, where
	local f = Instance.new("Folder")
	f.Name, f.Parent = "StoryDevices", workspace
	folder = f
	for _, d in list do
		local m = Instance.new("Model")
		m.Name = d.id
		local o: One = { d = table.clone(d), model = m, at = Vector3.new(d.x, d.y or 0, d.z), to = Vector3.new(d.x, d.y or 0, d.z), on = d.on == true, k = if d.on then 1 else 0, struck = -9, parts = {} }
		local build = BUILD[d.kind]
		if build then build(o) else warn("no device looks like", d.kind) end
		all[d.id] = o
		-- A small gold diamond says "this can be worked", without a word.
		if d.kind ~= "none" and d.by ~= "none" and d.kind ~= "plate" then
			local p = Instance.new("Part")
			p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "Sign", true, false, false, false, false
			p.Material, p.Color, p.Size, p.Transparency = Enum.Material.Neon, GOLD, Vector3.new(0.8, 0.8, 0.8), 1
			p.Parent = m
		end
		m.Parent = f
		put(o, 0)
		light(o)
	end
end
local function carry(id: number, what: string?)
	if held[id] then held[id]:Destroy(); held[id] = nil end
	if not what or not folder then return end
	local m = Instance.new("Model")
	m.Name = "Carried"
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Shape, p.Material, p.Size, p.Color = Enum.PartType.Ball, Enum.Material.Neon, Vector3.new(1.4, 1.4, 1.4), GOLD
	p.Parent = m
	if what == "flame" or what == "torch" then
		p.Color = Color3.fromRGB(255, 150, 60)
		local f = Instance.new("Fire")
		f.Size, f.Heat, f.Parent = 4, 8, p
	end
	m.PrimaryPart, m.Parent = p, folder
	held[id] = m
end
function Devices.message(kind: string, info: any)
	if kind == "carry" then carry(info.id, info.what); return end
	local o = info.id and all[info.id]
	if not o then return end
	if kind == "device" then
		o.d.state = info.state
		if o.on ~= info.on then
			o.on = info.on
			local at = origin + o.at + Vector3.new(0, 3, 0)
			Sfx.play("click", at, if info.on then 1.2 else 0.8, 1.6)
			if info.on then MoveFx.sparks(CFrame.new(at) * CFrame.Angles(math.pi / 2, 0, 0), "Fire", 8, 16, 1) end
			light(o)
		end
	elseif kind == "struck" then
		o.struck = os.clock()
		local at = origin + o.at + Vector3.new(0, 3, 0)
		Sfx.play(if o.d.kind == "bell" or o.d.kind == "chime" then "parry" else "block", at)
	elseif kind == "moved" then o.to = Vector3.new(info.x, info.y or o.at.Y, info.z) end
end
function Devices.step(dt: number, me: Vector3?)
	local now = os.clock()
	for _, o in all do
		local to = if o.on then 1 else 0
		local moving = (o.to - o.at).Magnitude > 0.01
		if moving then o.at = o.at:Lerp(o.to, 1 - math.exp(-dt * 14)) end
		if o.k ~= to then
			o.k = if math.abs(to - o.k) < 0.01 then to else o.k + (to - o.k) * (1 - math.exp(-dt * 10))
			light(o)
			moving = true
		end
		if moving or now < o.struck + 1.5 or o.d.state ~= nil then put(o, now) end
		local sign = o.model:FindFirstChild("Sign") :: BasePart?
		if sign then
			local shown = me ~= nil and (me - o.at).Magnitude < NEAR and (not o.on or o.d.toggle or o.d.gives ~= nil)
			sign.Transparency = if shown then 0.1 else 1
			if shown then sign.CFrame = CFrame.new(origin + o.at + Vector3.new(0, 8.6 + math.sin(now * 3) * 0.3, 0)) * CFrame.Angles(0, now * 2, 0) * CFrame.Angles(math.pi / 4, 0, math.pi / 4) end
		end
	end
	for id, m in held do
		local root = whose(id)
		if root and m.PrimaryPart then m.PrimaryPart.CFrame = CFrame.new(root.Position + Vector3.new(0, 4.4, 0)) end
	end
end
function Devices.clear()
	for id in table.clone(held) do carry(id, nil) end
	table.clear(all)
	if folder then folder:Destroy(); folder = nil end
end
return Devices
