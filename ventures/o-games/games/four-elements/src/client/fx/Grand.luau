--!strict
-- Large effects, each built from layers: a hot core, a body, sparks, smoke, light and
-- something left on the ground. Every one takes an element, so all four share the kit.
local Quality = require(script.Parent.Quality)
local Tempo = require(script.Parent.Tempo)
local Grand = {}

local Palette = require(script.Parent.Palette)
local C = Color3.fromRGB
-- white-hot, core, body, deep, ash
Grand.INK = Palette.table(function(look) return look.ink end) :: { [string]: { Color3 } }
local TEX = Palette.TEX
Grand.TEX = TEX
local GLOWS = { Fire = 1, Water = 0.6, Earth = 0.15, Air = 0.25 }
local UPWARD = CFrame.Angles(math.pi / 2, 0, 0) -- turns "forward" into "up"
Grand.UPWARD = UPWARD

local folder = Instance.new("Folder")
folder.Name = "Grand"
folder.Parent = workspace

-- Rock and ice take on the theme in use; without one nothing changes.
function Grand.skin(p: BasePart)
	local theme = Palette.theme()
	local other = theme and theme.solid and theme.solid[p.Material]
	if other then p.Color, p.Material = p.Color:Lerp(other[1], 0.8), other[2] or p.Material end
end
function Grand.part(size: Vector3, color: Color3, material: Enum.Material, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Shape = shape or Enum.PartType.Block
	p.Size, p.Color, p.Material = size, color, material
	Grand.skin(p)
	return p
end
local part = Grand.part
function Grand.holder(cf: CFrame): Part
	local p = part(Vector3.one * 0.1, Color3.new(), Enum.Material.Plastic)
	p.Transparency, p.CFrame, p.Parent = 1, cf, folder
	return p
end
local function spot(host: Instance, cf: CFrame?): Attachment
	local a = Instance.new("Attachment")
	if cf then a.CFrame = cf end
	a.Parent = host
	return a
end
Grand.spot = spot

local function curve(v: any): NumberSequence
	if type(v) == "number" then return NumberSequence.new(v) end
	local keys, n = {}, #v
	for i, x in v do
		table.insert(keys, if type(x) == "table" then NumberSequenceKeypoint.new(x[1], x[2]) else NumberSequenceKeypoint.new((i - 1) / (n - 1), x))
	end
	return NumberSequence.new(keys)
end
local function colors(v: { Color3 }): ColorSequence
	if #v == 1 then return ColorSequence.new(v[1]) end
	local keys = {}
	for i, c in v do table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#v - 1), c)) end
	return ColorSequence.new(keys)
end

export type Spray = {
	tex: string, color: { Color3 }, size: any, clear: any?, life: { number }, speed: { number }?, spread: number?,
	drag: number?, fall: Vector3?, glow: number?, turn: number?, squash: any?, facing: string?, rate: number?, lock: boolean?, front: number?, bright: number?,
}
function Grand.emitter(parent: Instance, o: Spray): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.Size = (TEX :: any)[o.tex] or o.tex, colors(o.color), curve(o.size)
	e.Transparency = curve(o.clear or { 0, 0, 1 })
	e.Lifetime = NumberRange.new(o.life[1], o.life[2] or o.life[1])
	local s = o.speed or { 0 }
	e.Speed, e.EmissionDirection = NumberRange.new(s[1], s[2] or s[1]), Enum.NormalId.Front
	e.SpreadAngle, e.Drag, e.Acceleration = Vector2.new(o.spread or 0, o.spread or 0), o.drag or 0, o.fall or Vector3.zero
	-- Fire that only adds light burns out to white by day, so flames keep some body.
	local flame = o.tex == "flame"
	e.LightEmission, e.LightInfluence, e.Brightness = if flame then 0.22 else o.glow or 1, 0, (o.bright or 1) * (if flame then 0.62 else 1)
	if o.turn then e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-o.turn, o.turn) end
	if o.squash then e.Squash = curve(o.squash) end
	if o.facing == "flat" then e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	elseif o.facing == "along" then e.Orientation = Enum.ParticleOrientation.VelocityParallel end
	e.LockedToPart, e.ZOffset, e.Rate, e.Enabled = o.lock == true, o.front or 0, o.rate or 0, o.rate ~= nil
	e.Parent = parent
	Tempo.track(e)
	return e
end
-- Fighters must be readable through everything: a layer that would hang between the lens
-- and one of them is drawn at a third of its strength.
local kept: { [Model]: boolean } = {}
function Grand.keep(model: Model, on: boolean?) kept[model] = if on == false then nil else true end
local function covers(at: Vector3, wide: number): boolean
	local eye = workspace.CurrentCamera.CFrame.Position
	for m in kept do
		local torso = m:FindFirstChild("UpperTorso") :: BasePart?
		if torso then
			local line = torso.Position - eye
			local far = line.Magnitude
			local along = (at - eye):Dot(line.Unit)
			if along > 0 and along < far - 1 and (at - eye - line.Unit * along).Magnitude < 1.5 + wide * 0.45 then return true end
		end
	end
	return false
end
Grand.covers = covers
local spent, spentAt = 0, 0
-- Throw `count` particles once.
function Grand.burst(cf: CFrame, count: number, o: Spray)
	local host = Grand.holder(cf)
	local e = Grand.emitter(spot(host), o)
	e.Enabled = false
	-- Many bright layers at once, near the lens, add up to a white screen. Each burst
	-- spends from a light budget that refills in about a third of a second; past it, new
	-- layers come out fewer, thinner and less bright. Dark smoke costs nothing.
	if o.tex ~= "smoke" and o.tex ~= "dot" then
		local wide = 0
		for _, key in e.Size.Keypoints do wide = math.max(wide, key.Value) end
		local far = math.max(3, (workspace.CurrentCamera.CFrame.Position - cf.Position).Magnitude)
		local now = os.clock()
		spent = spent * math.exp((spentAt - now) / 0.33)
		spentAt = now
		local ease = 1 / (1 + spent * 1.4)
		if covers(cf.Position, wide) then ease = math.min(ease, 0.15) end
		spent += count * math.min(1, (wide / far) ^ 2 * 0.35) * ease
		if ease < 0.95 then
			local keys = {}
			for i, key in e.Transparency.Keypoints do keys[i] = NumberSequenceKeypoint.new(key.Time, 1 - (1 - key.Value) * (0.25 + 0.75 * ease)) end
			e.Transparency = NumberSequence.new(keys)
			e.LightEmission *= ease
			count = math.max(1, count * (0.4 + 0.6 * ease))
		end
	end
	e:Emit(Quality.n(count))
	Tempo.clean(host, (o.life[2] or o.life[1]) + 0.15)
end
local burst = Grand.burst

function Grand.light(at: Vector3, color: Color3, range: number, bright: number, time: number)
	if not Quality.at(2) then return end
	local host = Grand.holder(CFrame.new(at))
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, math.min(60, range), 0, false
	l.Parent = host
	Tempo.run(time, function(k) l.Brightness = bright * 0.22 * math.min(1, k * 8) * (1 - k) ^ 1.4 end, function() host:Destroy() end)
end
-- Light close to the lens would white out the screen, so it shrinks with distance.
-- This is a safety rule for photosensitive players, not only a matter of looks.
local function near(at: Vector3, size: number): number
	return math.min(size, (workspace.CurrentCamera.CFrame.Position - at).Magnitude * 0.55)
end
function Grand.glow(at: Vector3, el: string, size: number, time: number, strength: number?)
	size = near(at, size)
	strength = (strength or 0.7) * 0.7
	local ink = Grand.INK[el]
	burst(CFrame.new(at), 1, { tex = "glow", color = { ink[2], ink[3] }, size = { size * 0.5, size, size * 0.8 }, clear = { 1 - (strength or 0.7), 1 - (strength or 0.7) * 0.6, 1 }, life = { time }, front = 1, glow = 0.6 })
end
function Grand.flare(at: Vector3, el: string, size: number, time: number)
	size = near(at, size)
	local ink = Grand.INK[el]
	burst(CFrame.new(at), 1, { tex = "star", color = { ink[2], ink[3] }, size = { size * 0.2, size * 0.8, 0 }, clear = { 0.1, 0.25, 1 }, life = { time }, turn = 40, front = 2 })
end
-- A shock ring lying in the plane whose normal is the look direction of `cf`.
function Grand.shock(cf: CFrame, el: string, size: number, time: number, clear: number?)
	local ink = Grand.INK[el]
	burst(cf, 1, { tex = "ring", color = { ink[1], ink[3] }, size = { { 0, size * 0.12 }, { 0.3, size * 0.7 }, { 1, size } }, clear = { clear or 0, 0.25, 1 }, life = { time }, speed = { 0.02 }, facing = "flat", bright = 2 })
end
function Grand.sparks(cf: CFrame, el: string, count: number, speed: number, spread: number, fall: number?, life: number?)
	local ink = Grand.INK[el]
	burst(cf, count, { tex = "dot", color = { ink[1], ink[2], ink[4] }, size = { 0.26, 0.2, 0 }, clear = { 0, 0, 0.6 }, squash = { 2.6, 1.6, 0 }, life = { (life or 0.7) * 0.4, life or 0.7 }, speed = { speed * 0.3, speed }, spread = spread, drag = 3, fall = Vector3.new(0, -(fall or 40), 0), facing = "along", glow = GLOWS[el] })
end
-- What only a theme has: its petals, leaves, sparks or snow. Nothing without one.
function Grand.motes(cf: CFrame, el: string, count: number, speed: number, spread: number, life: number)
	local own = Palette.now(el).mote
	if not own then return end
	local mote = table.clone(own) :: any
	mote.life, mote.speed, mote.spread, mote.drag = { life * 0.6, life * 1.3 }, { speed * 0.4, speed * 1.1 }, spread, 3
	burst(cf, math.ceil(count), mote)
end
-- The body of the element: flame, spray, dust or wind.
function Grand.body(cf: CFrame, el: string, count: number, size: number, speed: number, spread: number, life: number, rise: number?)
	local look = Palette.now(el)
	local ink, plain = look.ink, look == Palette.Base[el]
	local fire = el == "Fire"
	size = math.max(0.8, near(cf.Position, size * 2.2) / 2.2)
	burst(cf, count, { tex = look.puff or if fire then "flame" else "smoke", color = if fire and plain then { C(255, 222, 140), C(255, 156, 66), C(196, 48, 18) } else { ink[1], ink[2], ink[3] }, size = { size * 0.3, size * 0.9, size * 0.5 }, clear = { { 0, if fire then 0 else 0.3 }, { 0.5, if fire then 0.1 else 0.5 }, { 1, 1 } }, life = { life * 0.55, life }, speed = { speed * 0.35, speed }, spread = spread, drag = 3.4, fall = Vector3.new(0, rise or 8, 0), turn = 120, glow = GLOWS[el], bright = if fire then 2.4 else 1, front = -1.5 })
	Grand.motes(cf, el, count * 0.6, speed, spread, life)
end
function Grand.smoke(cf: CFrame, count: number, size: number, speed: number, spread: number, life: number, color: Color3?)
	if not Quality.at(2) then count *= 0.5 end
	local theme = Palette.theme()
	if theme and theme.dust then color = (color or C(70, 52, 48)):Lerp(theme.dust, 0.65) end
	burst(cf, count, { tex = "smoke", color = { color or C(70, 52, 48), C(38, 32, 34) }, size = { size * 0.4, size, size * 1.5 }, clear = { { 0, 1 }, { 0.15, 0.45 }, { 1, 1 } }, life = { life * 0.6, life }, speed = { speed * 0.4, speed }, spread = spread, drag = 2, fall = Vector3.new(0, 5, 0), turn = 40, glow = 0, front = -1 })
end

-- Glowing cracks that run outward along the floor, then cool.
function Grand.cracks(at: Vector3, el: string, reach: number, arms: number, stay: number)
	local ink = Grand.INK[el]
	for i = 1, Quality.n(arms) do
		local a = (i + math.random() * 0.7) / arms * math.pi * 2
		local from = at
		local pieces = 2 + math.floor(reach / 5)
		for s = 1, pieces do
			a += (math.random() - 0.5) * 0.9
			local long = reach / pieces * (0.8 + math.random() * 0.5)
			local to = from + Vector3.new(math.cos(a), 0, math.sin(a)) * long
			local wide = (1 - (s - 1) / pieces) * 0.24 + 0.05
			local p = part(Vector3.new(wide, 0.06, 0.05), ink[3], Enum.Material.Neon)
			local cf = CFrame.lookAt(from, to)
			p.CFrame, p.Transparency, p.Parent = cf, 1, folder
			Tempo.after((s - 1) * 0.035, function()
				p.Transparency = 0
				Tempo.run(0.05, function(k) p.Size = Vector3.new(wide, 0.06, long * k + 0.05); p.CFrame = cf * CFrame.new(0, 0, -long * k / 2) end)
				Tempo.run(stay, function(k) p.Color = ink[3]:Lerp(ink[4], k); p.Transparency = math.max(0, (k - 0.6) / 0.4) end, function() p:Destroy() end)
			end)
			from = to
		end
	end
end
-- Rocks torn loose: thrown up, or lifted to hang in the air and then dropped.
-- The colour of the floor under a point: what is thrown up out of it is made of it.
local GRASS = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true }
local under = RaycastParams.new()
under.FilterType = Enum.RaycastFilterType.Exclude
local function soil(at: Vector3): Color3
	local skip: { Instance } = { folder }
	for _, name in { "Fighters", "Epic", "Scars", "Fx" } do
		local f = workspace:FindFirstChild(name)
		if f then table.insert(skip, f) end
	end
	for _, m in workspace:GetChildren() do if m:FindFirstChildOfClass("Humanoid") then table.insert(skip, m) end end
	under.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(at + Vector3.new(0, 4, 0), Vector3.new(0, -90, 0), under)
	if not hit then return C(104, 92, 80) end
	if hit.Instance == workspace.Terrain then
		local good, c = pcall(function() return workspace.Terrain:GetMaterialColor(hit.Material) end)
		return if GRASS[hit.Material] or not good then C(134, 104, 73) else c
	end
	return if GRASS[hit.Material] then C(134, 104, 73) else (hit.Instance :: BasePart).Color -- under grass there is earth
end

function Grand.debris(at: Vector3, n: number, spread: number, speed: number, hang: number?, hot: string?)
	local earth = soil(at):Lerp(C(84, 70, 58), 0.35) -- the floor's colour, a little darker as broken ground is
	for _ = 1, Quality.n(n) do
		local s = 0.35 + math.random() ^ 3 * 1.3
		local p = part(Vector3.new(s, s * 0.7, s * 0.85), earth:Lerp(C(60, 52, 50), math.random() * 0.3), Enum.Material.Slate)
		local a, r = math.random() * math.pi * 2, math.sqrt(math.random()) * spread
		local from = at + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local v = Vector3.new(math.cos(a) * speed * 0.55, speed * (0.7 + math.random() * 0.8), math.sin(a) * speed * 0.55)
		local spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 12
		p.CFrame, p.Parent = CFrame.new(from), folder
		local function shy() -- a rock right in front of the lens would hide the fight
			local d = (workspace.CurrentCamera.CFrame.Position - p.Position).Magnitude
			p.LocalTransparencyModifier = math.clamp((13 - d) / 4, 0, 1)
		end
		if hot and math.random() < 0.4 then p.Material, p.Color = if hot == "Fire" then Enum.Material.CrackedLava else Enum.Material.Slate, if hot == "Fire" then Grand.INK.Fire[3] else Grand.INK[hot][4] end
		if hang then
			local high = 2 + math.random() * speed * 0.3
			Tempo.run(hang + 0.35, function(k)
				local t = k * (hang + 0.35)
				local y = if t < hang then high * (1 - (1 - t / hang) ^ 3) else high * (1 - ((t - hang) / 0.35) ^ 2)
				p.CFrame = CFrame.new(from + Vector3.new(0, y, 0)) * CFrame.Angles(spin.X * t * 0.3, spin.Y * t * 0.3, spin.Z * t * 0.3)
				shy()
			end, function() p:Destroy() end)
		else
			local life = 0.8 + math.random() * 0.5
			Tempo.run(life, function(k)
				local t = k * life
				local y = math.max(at.Y + s * 0.2, from.Y + v.Y * t - 60 * t * t)
				p.CFrame = CFrame.new(from.X + v.X * t, y, from.Z + v.Z * t) * CFrame.Angles(spin.X * t, spin.Y * t, spin.Z * t)
				p.Transparency = math.max(0, (k - 0.8) / 0.2)
				shy()
			end, function() p:Destroy() end)
		end
	end
end
-- Slabs of floor tipped up round a hollow, with heat in the cracks.
function Grand.crater(at: Vector3, el: string, r: number, stay: number)
	local n = Quality.n(math.floor(7 + r * 0.9))
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.3
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local size = Vector3.new(r * 5 / n + math.random(), 0.8 + math.random() * 0.8, r * 0.42 + math.random())
		local p = part(size, C(116, 98, 82):Lerp(C(72, 62, 56), math.random()), Enum.Material.Slate)
		local up = CFrame.lookAt(at + dir * r * 0.8, at + dir * r * 2) * CFrame.Angles(0.4 + math.random() * 0.35, 0, (math.random() - 0.5) * 0.4)
		local down = up - Vector3.new(0, size.Z, 0)
		p.CFrame, p.Parent = down, folder
		Tempo.run(0.08, function(k) p.CFrame = down:Lerp(up, 1 - (1 - k) ^ 3) end)
		Tempo.run(stay * 0.8, function() p.LocalTransparencyModifier = if (workspace.CurrentCamera.CFrame.Position - p.Position).Magnitude < 9 then 1 else 0 end)
		Tempo.after(stay * (0.8 + math.random() * 0.3), function() Tempo.run(0.5, function(k) p.CFrame = up:Lerp(down, k * k) end, function() p:Destroy() end) end)
	end
	Grand.cracks(at + Vector3.new(0, 0.12, 0), el, r * 1.5, 7, stay)
end

-- A strip of moving flame (or water, or wind) between two attachments.
local function ribbon(host: Instance, a: Attachment, b: Attachment, tex: string, color: { Color3 }, w0: number, w1: number, clear: any, scroll: number, long: number, bright: number): Beam
	local x = Instance.new("Beam")
	x.Attachment0, x.Attachment1, x.Width0, x.Width1 = a, b, w0, w1
	-- The textures fade out at their edges: "solid" is a plain strip, and glow always stretches.
	x.Texture = if tex == "solid" then "" else (TEX :: any)[tex]
	x.TextureMode = if tex == "glow" then Enum.TextureMode.Stretch else Enum.TextureMode.Wrap
	x.TextureLength, x.TextureSpeed = if tex == "glow" then 1 else long, scroll
	x.Color, x.Transparency, x.LightEmission, x.LightInfluence, x.Brightness = colors(color), curve(clear), if tex == "flame" then 0.5 elseif tex == "solid" then 0.35 elseif tex == "smoke" then 0.12 else 0.8, 0, if tex == "smoke" then math.min(1.1, bright * 0.5) else bright * (if tex == "flame" then 0.6 else 0.8)
	x.FaceCamera, x.Segments = true, 8
	x.Parent = host
	return x
end
Grand.ribbon = ribbon
-- A strip with a soft edge: three widths, each more solid than the last.
local function soft(host: Instance, a: Attachment, b: Attachment, hot: Color3, warm: Color3, cool: Color3, w0: number, w1: number, tail: number): { Beam }
	return {
		ribbon(host, a, b, "solid", { cool, cool }, w0, w1, { 0.78, 0.8, tail }, 0, 1, 1.2),
		ribbon(host, a, b, "solid", { warm, cool }, w0 * 0.66, w1 * 0.66, { 0.6, 0.65, tail }, 0, 1, 1.2),
		ribbon(host, a, b, "solid", { hot, warm }, w0 * 0.34, w1 * 0.34, { 0.2, 0.35, tail }, 0, 1, 1.4),
	}
end
Grand.soft = soft

-- A roaring column. Four ribbons of different speed and width, so it never looks tiled.
function Grand.pillar(at: Vector3, el: string, r: number, height: number, time: number)
	local ink = Grand.INK[el]
	local host = Grand.holder(CFrame.new(at))
	local a, b = spot(host, CFrame.new(0, -1, 0)), spot(host, CFrame.new(0, 1, 0))
	local fire = el == "Fire"
	local tex = if fire then "flame" else "smoke"
	local strips = {
		{ ribbon(host, a, b, "glow", { ink[3], ink[4] }, r * 5, r * 4, { 0.55, 0.7, 1 }, 0, height * 2, 1), r * 5 },
		{ ribbon(host, a, b, tex, { ink[2], ink[3] }, r * 3.6, r * 2.6, { 0, 0.1, 1 }, -3.2, r * 5, 3), r * 3.6 },
		{ ribbon(host, a, b, tex, { ink[1], ink[2] }, r * 2.4, r * 1.6, { 0, 0, 1 }, -4.6, r * 3.4, 4), r * 2.4 },
	}
	for i, x in soft(host, a, b, ink[1], ink[2], ink[3], 1, 1, 1) do table.insert(strips, { x, r * ({ 1.7, 0.9, 0.35 })[i] }) end
	Tempo.run(time, function(k)
		local h = height * (1 - (1 - math.min(1, k * 4)) ^ 3)
		b.Position = Vector3.new(0, h, 0)
		local swell = math.min(1, k * 7) * (1 - math.max(0, (k - 0.55) / 0.45) ^ 1.5) * (0.94 + 0.08 * math.sin(k * 60))
		-- Thinner when the lens is close, so a pillar never fills the whole picture.
		local eye = workspace.CurrentCamera.CFrame.Position
		swell *= math.clamp(((eye - at) * Vector3.new(1, 0, 1)).Magnitude / (r * 7), 0.2, 1)
		for _, s in strips do s[1].Width0, s[1].Width1 = s[2] * swell, s[2] * swell * 0.7 end
	end, function() host:Destroy() end)
	Grand.body(CFrame.new(at) * UPWARD, el, 10 + r * 2, r * 1.6, height * 1.7, 14, time * 0.9, 20)
	Grand.sparks(CFrame.new(at) * UPWARD, el, 14, height * 2.4, 22, 30, time + 0.3)
	Grand.shock(CFrame.new(at + Vector3.new(0, 0.3, 0)) * UPWARD, el, r * 9, 0.45)
end

-- The all-purpose detonation. `r` is how far it should read as dangerous.
function Grand.blast(at: Vector3, el: string, r: number, floor: number?)
	local ink = Grand.INK[el]
	local foot = Vector3.new(at.X, floor or at.Y, at.Z)
	Grand.glow(at, el, r * 1.9, 0.28, 0.8)
	Grand.flare(at, el, r * 1.7, 0.2)
	Grand.body(CFrame.new(at), el, 16 + r, r * 0.62, r * 7, 180, 0.6, 14)
	Grand.shock(CFrame.new(foot + Vector3.new(0, 0.4, 0)) * UPWARD, el, r * 4, 0.42)
	Tempo.after(0.07, function() Grand.shock(CFrame.new(foot + Vector3.new(0, 0.8, 0)) * UPWARD, el, r * 2.8, 0.5, 0.3) end)
	Grand.shock(CFrame.new(at) * CFrame.Angles(0, math.random() * 6, 0), el, r * 2.6, 0.3, 0.2)
	Grand.sparks(CFrame.new(at) * UPWARD, el, 22 + r * 2, r * 9, 85, 50, 0.9)
	Grand.light(at + Vector3.new(0, 3, 0), ink[3], r * 5, 9, 0.7)
	Tempo.after(0.09, function() Grand.smoke(CFrame.new(foot + Vector3.new(0, 1.5, 0)) * UPWARD, 5 + r * 0.5, r * 0.7, r * 1.6, 60, 1.5, if el == "Earth" then ink[3] else nil) end)
	if floor then
		Grand.debris(foot, 5 + r, r * 0.5, 14 + r * 2, nil, el)
		if r >= 7 then Grand.crater(foot, el, r * 0.55, 1.8) else Grand.cracks(foot + Vector3.new(0, 0.12, 0), el, r, 6, 1.3) end
	end
end

-- A small sun: churning core, corona, rays and falling embers. Drive it with `at` and `size` (0 to 1).
export type Sun = { set: (Vector3, number) -> (), stop: () -> () }
function Grand.sun(el: string, r: number): Sun
	local ink = Grand.INK[el]
	local core = part(Vector3.one, ink[4]:Lerp(ink[3], 0.85), if el == "Fire" then Enum.Material.CrackedLava else Enum.Material.Neon, Enum.PartType.Ball)
	local shell = part(Vector3.one, ink[4], Enum.Material.Neon, Enum.PartType.Ball)
	shell.Transparency = 1
	core.Parent, shell.Parent = folder, folder
	local at = spot(core)
	local corona = Grand.emitter(at, { tex = "glow", color = { ink[2], ink[3] }, size = r * 3.4, clear = { 1, 0.5, 1 }, life = { 0.5 }, rate = 9, lock = true, front = -1 })
	local rays = Grand.emitter(at, { tex = "star", color = { ink[1], ink[3] }, size = r * 4.4, clear = { 1, 0.8, 1 }, life = { 0.8 }, rate = 4, turn = 30, lock = true, front = 1 })
	local skin = Grand.emitter(core, { tex = if el == "Fire" then "flame" else "smoke", color = { ink[1], ink[2], ink[3] }, size = { r * 0.6, r * 1.35, r * 0.7 }, clear = { 1, 0.1, 1 }, life = { 0.4, 0.75 }, speed = { r * 0.2, r * 0.8 }, spread = 180, rate = 64 * (Quality.level / 3), turn = 120, bright = 2.6, front = r * 0.35 })
	skin.Shape, skin.ShapeStyle = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface
	local drip = Grand.emitter(core, { tex = "dot", color = { ink[1], ink[3] }, size = { 0.3, 0 }, life = { 0.6, 1.2 }, speed = { 4, 16 }, spread = 180, rate = 40 * (Quality.level / 3), fall = Vector3.new(0, -26, 0), squash = 1.6, facing = "along" })
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = ink[3], 60, 0, core
	local live = true
	return {
		set = function(p: Vector3, k: number)
			if not live then return end
			local d = math.max(0.1, r * 2 * k) * (1 + 0.03 * math.sin(os.clock() * 31))
			core.Size, shell.Size = Vector3.one * d * 0.8, Vector3.one * d * 1.12
			core.CFrame = CFrame.new(p) * CFrame.Angles(0, os.clock() * 2, 0)
			shell.CFrame = core.CFrame
			local cap = near(p, r * 4.4 * k)
			corona.Size, rays.Size = NumberSequence.new(math.min(r * 3.4 * k, cap)), NumberSequence.new(cap)
			l.Brightness = 1.6 * k
		end,
		stop = function()
			live = false
			for _, e in { corona, rays, skin, drip } do e.Enabled = false end
			core.Transparency, shell.Transparency, l.Enabled = 1, 1, false
			Tempo.clean(core, 1.3)
			Tempo.clean(shell, 0.1)
		end,
	}
end

-- A serpent of the element: a carved head with horns and an opening jaw, a body of
-- scrolling flame that follows the exact path the head took, and a burning mane.
-- `path(k)` gives the head's place in the world for k from 0 to 1.
function Grand.serpent(el: string, path: (number) -> Vector3, time: number, scale: number, done: (() -> ())?)
	local ink = Grand.INK[el]
	-- Fire burns from within; anything else is lit like a body, one shade deeper, or it whites out.
	local fiery = el == "Fire"
	local tint = if fiery then ink else { ink[2], ink[3], ink[3]:Lerp(ink[4], 0.6), ink[4], ink[5] }
	local s = scale
	local host = Grand.holder(CFrame.new(path(0)))
	local bits: { { p: BasePart, at: CFrame, jaw: boolean? } } = {}
	local skin = if el == "Fire" then Enum.Material.CrackedLava elseif el == "Earth" then Enum.Material.Slate else Enum.Material.SmoothPlastic
	-- Rounded pieces that overlap, so the head reads as one smooth shape.
	local function bit(size: Vector3, at: CFrame, color: Color3, kind: string?, jaw: boolean?, material: Enum.Material?)
		local p = part(size * s, color, material or skin, if kind == "wedge" then Enum.PartType.Wedge else nil)
		if kind ~= "wedge" then
			local m = Instance.new("SpecialMesh")
			m.MeshType, m.Parent = Enum.MeshType.Sphere, p
		end
		p.Parent = host
		table.insert(bits, { p = p, at = CFrame.new(at.Position * s) * at.Rotation, jaw = jaw })
	end
	local flip = CFrame.Angles(0, math.pi, 0)
	local NEON = Enum.Material.Neon
	-- Hide is dark, so the outline reads against its own fire; the light comes from inside.
	local hide, bone = ink[4]:Lerp(ink[5], if el == "Fire" then 0.5 else 0.45), ink[5]:Lerp(Color3.new(), 0.45)
	local heat, fang = ink[3]:Lerp(ink[4], 0.35), C(168, 148, 126)
	bit(Vector3.new(2, 1.6, 2.7), CFrame.new(0, 0.2, 0.7), hide) -- skull
	bit(Vector3.new(1.5, 1.05, 3.1), CFrame.new(0, 0.12, -1.15) * CFrame.Angles(-0.1, 0, 0), hide) -- muzzle
	bit(Vector3.new(0.95, 0.72, 1.3), CFrame.new(0, 0.1, -2.45), hide) -- snout
	bit(Vector3.new(1.3, 0.55, 3), CFrame.new(0, -0.62, -0.9), hide, nil, true) -- jaw
	bit(Vector3.new(0.7, 0.5, 0.9), CFrame.new(0, -0.62, -2.15), hide, nil, true) -- chin
	bit(Vector3.new(0.95, 0.36, 2.7), CFrame.new(0, -0.38, -0.9), heat, nil, true, NEON) -- the furnace in its mouth
	for _, side in { -1, 1 } do
		bit(Vector3.new(0.5, 0.42, 1.7), CFrame.new(0.62 * side, 0.72, -0.45) * CFrame.Angles(-0.22, 0.16 * side, 0.3 * side), bone) -- heavy brow
		bit(Vector3.new(0.3, 0.26, 0.62), CFrame.new(0.78 * side, 0.42, -0.62) * CFrame.Angles(-0.25, 0.22 * side, 0), ink[3]:Lerp(ink[2], 0.3), nil, false, NEON) -- eye
		bit(Vector3.new(0.2, 0.14, 0.26), CFrame.new(0.3 * side, 0.32, -2.9), heat, nil, false, NEON) -- nostril
		for i = 0, 2 do -- swept cheek spines
			bit(Vector3.new(0.3, 0.5 - i * 0.08, 2 - i * 0.3), CFrame.new((1 + i * 0.12) * side, 0.35 - i * 0.5, 1.7 + i * 0.1) * CFrame.Angles(0.25 - i * 0.25, -0.5 * side, 0) * flip, hide, "wedge")
		end
		-- Horns: one long curve of narrowing pieces.
		local h = CFrame.new(0.6 * side, 0.85, 0.9) * CFrame.Angles(0.75, 0.3 * side, 0)
		for i = 0, 5 do
			local w = 0.6 * (1 - i / 6.4)
			bit(Vector3.new(w, w, 1.15), h * CFrame.new(0, 0, 0.4), if i < 4 then bone else bone:Lerp(ink[2], (i - 3) / 2.2), nil, false, if i == 5 then NEON else nil)
			h = h * CFrame.new(0, 0, 0.72) * CFrame.Angles(-0.2, 0.05 * side, 0)
		end
		for i = 0, 3 do
			local long = if i == 0 then 0.85 else 0.5 - i * 0.05
			bit(Vector3.new(0.17, long, 0.2), CFrame.new((0.34 + i * 0.07) * side, -0.32 - long * 0.15, -2.45 + i * 0.55) * CFrame.Angles(0.15, 0, 0), fang, nil, false, Enum.Material.SmoothPlastic) -- fangs
			if i > 0 then bit(Vector3.new(0.14, 0.42, 0.16), CFrame.new((0.3 + i * 0.06) * side, -0.32, -2.5 + i * 0.5), fang, nil, true, Enum.Material.SmoothPlastic) end
		end
	end
	for i = 0, 3 do bit(Vector3.new(0.18, 0.9 - i * 0.05, 0.9), CFrame.new(0, 1 - i * 0.05, 0.2 + i * 0.75) * CFrame.Angles(0.5, 0, 0) * flip, heat, "wedge", false, NEON) end -- crest
	local mane = spot(host, CFrame.new(0, 0.2 * s, 2.2 * s))
	Grand.emitter(mane, { tex = if el == "Fire" then "flame" else "smoke", color = { tint[1], tint[2], tint[3] }, glow = if fiery then 1 else 0.1, size = { 1.2 * s, 2.4 * s, 0.6 * s }, clear = { 0.1, 0.15, 1 }, life = { 0.25, 0.5 }, speed = { 2, 7 }, spread = 40, rate = 46 * (Quality.level / 3), turn = 160, bright = if fiery then 2 else 0.9, front = -2.5 * s })
	Grand.emitter(mane, { tex = "dot", color = { ink[1], ink[3] }, size = { 0.26, 0 }, life = { 0.4, 0.9 }, speed = { 4, 14 }, spread = 70, rate = 40 * (Quality.level / 3), fall = Vector3.new(0, 6, 0), squash = 1.4, facing = "along" })
	local halo = Grand.emitter(mane, { tex = "glow", color = { ink[2], ink[3] }, size = 8 * s, clear = { 1, 0.75, 1 }, life = { 0.3 }, rate = 10, lock = true, front = -4 * s })
	halo.LockedToPart = true
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = ink[3], math.min(60, 26 * s), 1.1, host

	-- The body remembers where the head has been.
	local NODES = if Quality.at(3) then 12 elseif Quality.at(2) then 9 else 6
	local nodes, strips = {}, {}
	for i = 1, NODES do
		nodes[i] = spot(workspace.Terrain)
		local f = 1 - (i - 1) / NODES
		if i % 2 == 0 then -- the hide burns
			Grand.emitter(nodes[i], { tex = if el == "Fire" then "flame" else "smoke", color = { tint[1], tint[2], tint[4] }, size = { 1.1 * s * f + 0.4, 2.1 * s * f + 0.4, 0.3 }, clear = { 0.15, 0.2, 1 }, life = { 0.2, 0.42 }, speed = { 1, 4 }, spread = 180, rate = 34 * (Quality.level / 3), turn = 160, fall = Vector3.new(0, 9, 0), bright = if fiery then 1.8 else 0.9, glow = if fiery then 1 else 0.05 })
		end
	end
	for i = 1, NODES - 1 do
		local u, v = 1 - (i - 1) / (NODES - 1), 1 - i / (NODES - 1)
		local fat = function(x: number): number return s * (0.5 + 2.3 * x ^ 0.7) end
		table.insert(strips, ribbon(host, nodes[i], nodes[i + 1], if el == "Fire" then "flame" else "smoke", { tint[2], tint[3] }, fat(u) * 2, fat(v) * 2, 0, 2.4, 1.7 * s, 2.8))
		for _, x in soft(host, nodes[i], nodes[i + 1], tint[2], tint[3], tint[4], fat(u) * 1.1, fat(v) * 1.1, 0.8) do
			-- Even along its length, so the joints between pieces do not show.
			x.Transparency = NumberSequence.new(x.Transparency.Keypoints[1].Value)
			table.insert(strips, x)
		end
	end
	local trail: { Vector3 } = { path(0) }
	local STEP, LONG = 0.6 * s, 2.0 * s -- spacing of remembered points, and of body joints
	local dir = Vector3.zAxis
	local function lay()
		-- Joints sit at even distances back along the trail, and each curve follows it.
		local left, n, from = 0, 1, trail[#trail]
		nodes[1].WorldPosition = from
		local want = LONG
		for i = #trail - 1, 1, -1 do
			local d = (trail[i] - from).Magnitude
			while left + d >= want and n < NODES do
				n += 1
				nodes[n].WorldPosition = from:Lerp(trail[i], (want - left) / math.max(d, 1e-3))
				want += LONG
			end
			left += d
			from = trail[i]
		end
		for i = n + 1, NODES do nodes[i].WorldPosition = from end
		for i = 1, NODES do
			local a, b = nodes[math.max(1, i - 1)].WorldPosition, nodes[math.min(NODES, i + 1)].WorldPosition
			if (b - a).Magnitude > 0.05 then nodes[i].WorldCFrame = CFrame.lookAt(nodes[i].WorldPosition, nodes[i].WorldPosition + (b - a)) * CFrame.Angles(0, math.pi / 2, 0) end
		end
		for i, x in strips do
			local k = math.ceil(i / 4)
			local c = (nodes[k].WorldPosition - nodes[k + 1].WorldPosition).Magnitude / 3
			x.CurveSize0, x.CurveSize1 = c, c
			x.Enabled = c > 0.05
		end
	end
	Tempo.run(time, function(k)
		local p = path(k)
		local was = trail[#trail]
		if (p - was).Magnitude > 1e-3 then dir = dir:Lerp((p - was).Unit, 0.5) end
		if (p - was).Magnitude >= STEP then
			table.insert(trail, p)
			if #trail > 90 then table.remove(trail, 1) end
		end
		local grow = math.min(1, k * 8)
		local head = CFrame.lookAt(p, p + (if dir.Magnitude > 0.05 then dir else Vector3.zAxis))
		host.CFrame = head
		local jaw = CFrame.new(0, -0.2 * s, 0.2 * s) * CFrame.Angles(-0.42 - 0.35 * math.sin(k * math.pi) ^ 2, 0, 0) * CFrame.new(0, 0.2 * s, -0.2 * s)
		for _, b in bits do b.p.CFrame = head * (if b.jaw then jaw else CFrame.identity) * CFrame.new(b.at.Position * grow) * b.at.Rotation end
		lay()
	end, function()
		for _, b in bits do b.p:Destroy() end
		for _, d in host:GetDescendants() do if d:IsA("ParticleEmitter") then d.Enabled = false end end
		for _, n in nodes do local e = n:FindFirstChildOfClass("ParticleEmitter"); if e then e.Enabled = false end end
		l.Enabled = false
		-- The body burns away from the tail as the head is gone.
		Tempo.run(0.35, function(k)
			for i, x in strips do x.Transparency = NumberSequence.new(math.clamp(k * 1.7 + i / #strips - 0.7, 0, 1)) end
		end, function()
			for _, n in nodes do n:Destroy() end
			host:Destroy()
		end)
		if done then done() end
	end)
end
-- A great bird of the element: long feathers fan out from two beating arms, a tail streams
-- behind, and everything trails fire. `path(k)` is where its breast is.
function Grand.bird(el: string, path: (number) -> Vector3, time: number, scale: number)
	local ink, s = Grand.INK[el], scale
	local host = Grand.holder(CFrame.new(path(0)))
	local tex = if el == "Fire" then "flame" else "smoke"
	local body: { { p: BasePart, at: CFrame } } = {}
	local coal = ink[4]:Lerp(ink[5], 0.35)
	local function bit(size: Vector3, at: CFrame, color: Color3, shape: Enum.PartType?)
		local p = part(size * s, color, if color == ink[2] or color == ink[3] then Enum.Material.Neon elseif el == "Fire" then Enum.Material.CrackedLava else Enum.Material.SmoothPlastic, shape)
		p.Parent = host
		table.insert(body, { p = p, at = CFrame.new(at.Position * s) * at.Rotation })
	end
	local W = Enum.PartType.Wedge
	bit(Vector3.new(0.9, 0.9, 3), CFrame.new(0, 0, 0), coal)
	bit(Vector3.new(0.55, 0.6, 2.2), CFrame.new(0, 0.5, -2.4) * CFrame.Angles(0.3, 0, 0), coal)
	bit(Vector3.new(0.95, 0.9, 1.2), CFrame.new(0, 0.95, -3.7), coal)
	bit(Vector3.new(0.4, 0.5, 1.1), CFrame.new(0, 0.85, -4.7), ink[3], W)
	for i = 0, 2 do bit(Vector3.new(0.16, 0.3, 1.5 - i * 0.2), CFrame.new(0, 1.55 + i * 0.2, -3.1 + i * 0.5) * CFrame.Angles(0.5 + i * 0.25, 0, 0), ink[3]) end -- crest
	for _, side in { -1, 1 } do bit(Vector3.new(0.12, 0.2, 0.34), CFrame.new(0.46 * side, 1.1, -3.9), ink[2]) end
	-- Feathers are ribbons from the arm to a tip that drags behind the beat.
	local N = if Quality.at(3) then 7 elseif Quality.at(2) then 5 else 4
	local feathers = {}
	for _, side in { -1, 1 } do
		for i = 1, N do
			local a, b = spot(host), spot(host)
			local w = s * (3.1 + i / N * 1.5)
			ribbon(host, a, b, tex, { ink[2], ink[3] }, w * 2.1, w * 1.1, { 0, 0.1, 0.9 }, 2.6, 2.4 * s, 3)
			soft(host, a, b, ink[2], ink[3], ink[4], w * 0.95, w * 0.12, 1)
			table.insert(feathers, { a = a, b = b, side = side, u = i / N })
		end
	end
	-- The arm that carries them.
	local shoulder = { [-1] = spot(host, CFrame.new(-0.6 * s, 0.3 * s, 0)), [1] = spot(host, CFrame.new(0.6 * s, 0.3 * s, 0)) }
	local last: { [number]: Attachment } = { [-1] = shoulder[-1], [1] = shoulder[1] }
	for _, f in feathers do
		local w = s * 2.3 * (1.15 - f.u * 0.75)
		ribbon(host, last[f.side], f.a, tex, { ink[1], ink[2] }, w * 2.2, w * 2, 0, 3, 1.4 * s, 3)
		for _, x in soft(host, last[f.side], f.a, ink[1], ink[2], ink[3], w, w * 0.85, 0.8) do x.Transparency = NumberSequence.new(x.Transparency.Keypoints[1].Value) end
		last[f.side] = f.a
	end
	local tail = {}
	for i = -1, 1 do
		local a, b = spot(host, CFrame.new(0, 0, 1.5 * s)), spot(host)
		ribbon(host, a, b, tex, { ink[2], ink[4] }, 2.4 * s, 1.2 * s, { 0, 0.2, 1 }, 2.6, 2.4 * s, 3)
		soft(host, a, b, ink[2], ink[3], ink[4], s, 0.2 * s, 1)
		table.insert(tail, { b = b, i = i })
	end
	local core = spot(host)
	Grand.emitter(core, { tex = tex, color = { ink[1], ink[2], ink[3] }, size = { 1.8 * s, 2.8 * s, 0.6 * s }, clear = { 0.05, 0.15, 1 }, life = { 0.18, 0.4 }, speed = { 1, 6 }, spread = 180, rate = 110 * (Quality.level / 3), turn = 160, bright = 2.4 })
	Grand.emitter(core, { tex = "dot", color = { ink[1], ink[3] }, size = { 0.34, 0 }, life = { 0.5, 1.1 }, speed = { 4, 18 }, spread = 180, rate = 60 * (Quality.level / 3), fall = Vector3.new(0, -14, 0), squash = 1.4, facing = "along" })
	Grand.emitter(core, { tex = "glow", color = { ink[2], ink[3] }, size = 15 * s, clear = { 1, 0.6, 1 }, life = { 0.3 }, rate = 10, lock = true, front = -2 })
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = ink[3], 60, 1.5, host
	local was, look, bank = path(0), Vector3.zAxis, 0
	Tempo.run(time, function(k)
		local p = path(k)
		local d = p - was
		if d.Magnitude > 0.02 then
			local to = look:Lerp(d.Unit, 0.35)
			bank += (math.clamp(look:Cross(to).Y * 9, -0.9, 0.9) - bank) * 0.2
			look = to
		end
		was = p
		local up = if math.abs(look.Unit.Y) > 0.97 then Vector3.xAxis else Vector3.yAxis
		local cf = CFrame.lookAt(p, p + look, up) * CFrame.Angles(0, 0, bank)
		host.CFrame = cf
		local grow = math.min(1, k * 9)
		for _, b in body do b.p.CFrame = cf * b.at end
		-- Wings fold back in a dive.
		local fold = math.clamp(-look.Unit.Y, 0, 1)
		local beat = math.sin(k * time * 13)
		for _, f in feathers do
			local span = s * 8.5 * f.u * grow * (1 - fold * 0.45)
			local high = s * (1.2 + beat * 3.4 * f.u ^ 1.3) * (1 - fold)
			local root = Vector3.new(f.side * (0.5 * s + span), high, (-1.6 * math.sin(f.u * math.pi) + fold * 4 * f.u) * s)
			local long = s * (3.2 + 3.6 * f.u) * grow
			f.a.Position = root
			f.b.Position = root + Vector3.new(f.side * long * 0.55 * f.u, -beat * 1.1 * s * f.u, long)
		end
		for _, t in tail do t.b.Position = Vector3.new(t.i * 2.4 + math.sin(k * time * 9 + t.i) * 0.8, -0.4, 9 * grow) * s end
	end, function()
		for _, b in body do b.p.Transparency = 1 end
		for _, x in host:GetDescendants() do
			if x:IsA("ParticleEmitter") or x:IsA("Beam") then x.Enabled = false end
		end
		l.Enabled = false
		Tempo.clean(host, 1.1)
	end)
end
return Grand
