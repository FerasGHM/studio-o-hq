--!strict
-- Skyhaven Garden: the kite festival on a garden that floats over a sea of clouds.
--   north (-z)  the round palace on its own island, falls pouring into the clouds, the great wheel of bells
--   east  (+x)  the thousand-year blossom tree, spectators and lanterns under it
--   south (+z)  five windmills on islands joined by rope bridges; they face the wind, and so the ring
--   west  (-x)  open sky: sky junks, a flock of cranes, the giant koi kite; the sun sets here
-- The wind bends projectiles towards +z, so all that hangs loose streams that way.
-- Round 1 is a clear morning, round 2 a gusty afternoon with dark clouds below, round 3 a pink and golden sunset.
local Kit = require(script.Parent.Kit)
local Life = require(script.Parent.Life)
local People = require(script.Parent.People)
local Quality = require(script.Parent.Parent.Parent.fx.Quality)
local Scene, part, smoke, at, facing, add, smooth, rgb = Kit.Scene, Kit.part, Kit.smoke, Kit.at, Kit.facing, Kit.add, Kit.smooth, Kit.rgb
local M, BALL, TUBE, WHITE, BLACK, WOOD, TAU = Kit.M, Kit.BALL, Kit.TUBE, Kit.WHITE, Kit.BLACK, Kit.WOOD, Kit.TAU
local PLAIN, NEON = M.SmoothPlastic, M.Neon
local GOLD, IVORY, JADE, TEAL, CORAL, ROSE, LAMP = rgb(232, 178, 78), rgb(246, 238, 224), rgb(74, 168, 150), rgb(38, 128, 148), rgb(236, 98, 78), rgb(246, 160, 190), rgb(255, 200, 112)
local KITES = { CORAL, rgb(255, 196, 70), rgb(70, 170, 214), rgb(240, 120, 170), rgb(122, 196, 110), rgb(150, 110, 206) }
local ang, cfn, v3 = CFrame.Angles, CFrame.new, Vector3.new

local HOURS: { Scene.Light } = {
	{ clock = 10.2, bright = 1.9, expose = 0, ambient = rgb(128, 134, 150), outdoor = rgb(152, 158, 174), air = rgb(206, 232, 255), decay = rgb(160, 200, 240), haze = 1.2, density = 0.24, glare = 0.1, tint = rgb(255, 253, 248), sat = 0.14, contrast = 0.1 },
	{ clock = 15.6, bright = 1.8, expose = 0.04, ambient = rgb(138, 138, 158), outdoor = rgb(158, 158, 180), air = rgb(160, 168, 206), decay = rgb(112, 116, 166), haze = 1.8, density = 0.32, glare = 0.1, tint = rgb(246, 248, 255), sat = 0.08, contrast = 0.12 },
	{ clock = 17.72, bright = 2.2, expose = 0.16, ambient = rgb(154, 134, 154), outdoor = rgb(170, 150, 172), air = rgb(255, 178, 176), decay = rgb(214, 104, 150), haze = 1.6, density = 0.26, glare = 0.5, tint = rgb(255, 244, 240), sat = 0.14, contrast = 0.1 },
}
-- The sea of clouds in each round: its light and its dark colour
local SEA = { { rgb(202, 214, 230), rgb(146, 176, 214) }, { rgb(160, 162, 200), rgb(88, 92, 140) }, { rgb(255, 206, 170), rgb(226, 128, 172) } }

---------------------------------------------------------------- The wind
local force, blow, looped = 0, 0, -99 -- how hard it blows; time as the wind counts it; when the kites last looped
local hour = 1
local lit: { { p: Part, own: Color3, glow: Color3 } } = {} -- glows in round 3
local function glows(p: Part, glow: Color3): Part table.insert(lit, { p = p, own = p.Color, glow = glow }); return p end
local function unseen(f: Instance, size: Vector3, cf: CFrame): Part
	local p = part(f, size, cf, BLACK, PLAIN); p.Transparency = 1
	return p
end
local function weather(f: Instance, o: Vector3)
	local BASE, EVERY = { 0.25, 0.7, 0.4 }, 25; force, blow, looped = 0, 0, -99
	-- Petals cross the ring all the time, few and small; a gust brings many.
	local function petals(size: Vector3, p: Vector3, rate: number, life: number, big: number, fast: number): ParticleEmitter
		local e = smoke(unseen(f, size, cfn(o + p)), "sparkles_main.dds", rgb(255, 160, 198), rgb(255, 214, 230), big, if rate > 0 then Quality.n(rate) else 0, life, fast, 0, 0.05)
		e.EmissionDirection, e.SpreadAngle, e.Acceleration = Enum.NormalId.Back, Vector2.new(12, 7), v3(0, -1.1, 1.5)
		return e
	end
	local near, tree = petals(v3(130, 14, 1), v3(0, 14, -74), 13, 6, 0.9, 21), petals(v3(60, 18, 50), v3(122, 36, -4), 8, 5, 1.4, 21)
	local sweep = petals(v3(150, 24, 8), v3(0, 17, -88), 0, 4.2, 2, 46) -- only when a blow has landed
	-- Long thin streaks of air, high up on both sides
	for i = 1, 8 do
		local side = if i % 2 == 0 then 1 else -1; local host = unseen(f, Vector3.one, cfn(o + v3(side * (84 + i * 7), 22 + i * 13 % 26, (i - 4.5) * 14)))
		local a, b = Instance.new("Attachment"), Instance.new("Attachment"); a.Position, b.Position = v3(0, 0, -50), v3(0, 5, 50); a.Parent, b.Parent = host, host
		local air = Instance.new("Beam"); air.Attachment0, air.Attachment1, air.FaceCamera, air.Segments = a, b, true, 4
		air.Texture, air.TextureMode, air.TextureLength, air.TextureSpeed = "rbxasset://textures/particles/smoke_main.dds", Enum.TextureMode.Wrap, 64, 0.7
		air.Width0, air.Width1, air.LightInfluence = 1.6, 0.8, 0.5
		air.Transparency, air.Parent = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) }), host
	end
	local last, gone, gale = 0, -1, -99
		Life.move(o, 1e4, function(t)
		local dt = math.clamp(t - last, 0, 0.2); last = t; local n, k = t // EVERY, t % EVERY
		if n ~= gone then gone = n; near:Emit(Quality.n(if hour == 2 then 44 else 20)); tree:Emit(Quality.n(24)) end
		local swell = smooth(0, 1.2, k) * (1 - smooth(3, 6.5, k)) * (if hour == 2 then 0.9 else 0.5)
		force = BASE[hour] + math.max(swell, 1.1 * (1 - smooth(0.8, 4, t - gale))) + math.sin(t * 0.9) * 0.08; blow += dt * (0.6 + force)
	end)
	local function answer() gale, looped = last, last; sweep:Emit(Quality.n(90)) end
	for _, kind in { "ko", "ult", "end" } do Life.on(kind, answer) end
	Life.on("round", function(info)
		hour = math.clamp(info.round or 1, 1, 3)
		for _, l in lit do l.p.Color, l.p.Material = if hour == 3 then l.glow else l.own, if hour == 3 then NEON else PLAIN end
	end)
end

---------------------------------------------------------------- Shapes
local function disc(f: Instance, cf: CFrame, r: number, h: number, c: Color3, m: Enum.Material?): Part return part(f, v3(h, r * 2, r * 2), cf * ang(0, 0, math.pi / 2), c, m or PLAIN, TUBE) end
-- Round and as flat as you like; a plain Ball is always even.
local function puff(f: Instance, size: Vector3, cf: CFrame, c: Color3): Part
	local p = part(f, size, cf, c, PLAIN); local mesh = Instance.new("SpecialMesh"); mesh.MeshType, mesh.Parent = Enum.MeshType.Sphere, p
	return p
end
-- A square beam from a to b
local function bar(f: Instance, a: Vector3, b: Vector3, w: number, c: Color3, m: Enum.Material?): Part
	return part(f, v3(w, w, (b - a).Magnitude + w * 0.4), CFrame.lookAt(a:Lerp(b, 0.5), b), c, m or PLAIN)
end
-- An island in the air: grass above, ragged rock narrowing to a point below
local function isle(p: Vector3, r: number, deep: number)
	add("cylinder", cfn(p - v3(0, 2, 0)), 4, r, M.Grass)
	for k = 0, 4 do
		local s = r * (0.93 - k * 0.19)
		add("cylinder", cfn(p - v3(math.sin(k * 2 + r) * r * 0.05, 4 + deep * (k + 0.5) / 5, math.cos(k * 3) * r * 0.05)), deep / 5 + 1, s, if k % 2 == 0 then M.Slate else M.Rock)
	end
end
local function blossom(f: Instance, p: Vector3, h: number, c: Color3)
	bar(f, p, p + v3(h * 0.04, h * 0.7, h * 0.1), h * 0.1, WOOD, M.Wood)
	for k = 1, 4 do
		local off = if k == 4 then v3(0, h * 0.95, h * 0.1) else at(k * 2.1 + h, h * 0.3, h * 0.72 + k * 0.4)
		puff(f, v3(h * 0.66, h * 0.42, h * 0.7), cfn(p + off), c:Lerp(WHITE, k * 0.07))
	end
end
-- Flat-topped pine of a rock garden
local function pine(f: Instance, p: Vector3, h: number)
	bar(f, p, p + v3(0, h * 0.5, h * 0.18), h * 0.09, WOOD, M.Wood); bar(f, p + v3(0, h * 0.5, h * 0.18), p + v3(0, h * 0.9, h * 0.06), h * 0.07, WOOD, M.Wood)
	for k, c in { { 0, 0.98, 0.1, 0.62 }, { 0.2, 0.7, 0.42, 0.5 }, { -0.24, 0.6, -0.04, 0.46 } } do puff(f, v3(c[4] * h, h * 0.2, c[4] * h), cfn(p + v3(c[1], c[2], c[3]) * h), rgb(62, 132, 96):Lerp(rgb(110, 172, 104), k / 4)) end
end

---------------------------------------------------------------- North: the palace and its wheel
local function tower(f: Instance, cf: CFrame, r: number, floors: number, h: number)
	local y = 0
	for k = 0, floors - 1 do
		local w = r * (1 - k * 0.17); disc(f, cf * cfn(0, y + h / 2, 0), w, h, IVORY); disc(f, cf * cfn(0, y + 0.5, 0), w + 1.2, 1, GOLD)
		for i = -2, 2 do
			local side = cf * ang(0, i * 0.56, 0); part(f, v3(0.7, h, 0.6), side * cfn(0, y + h / 2, -w), if i % 2 == 0 then CORAL else GOLD, PLAIN)
			if i < 2 then glows(part(f, v3(w * 0.26, h * 0.5, 0.4), cf * ang(0, (i + 0.5) * 0.56, 0) * cfn(0, y + h * 0.52, -w + 0.1), rgb(96, 148, 164), PLAIN), LAMP) end
		end
		y += h
		-- A round roof: a golden eave, then blue tiles in steps
		disc(f, cf * cfn(0, y + 0.1, 0), w * 1.52 + 0.6, 0.7, GOLD)
		for s = 0, 3 do disc(f, cf * cfn(0, y + 0.9 + s * h * 0.12, 0), w * (1.5 - s * 0.24), h * 0.14 + 0.3, TEAL:Lerp(JADE, s * 0.2)) end
		y += h * 0.46
	end
	part(f, v3(0.8, h * 0.9, 0.8), cf * cfn(0, y + h * 0.4, 0), GOLD, PLAIN); part(f, v3(2.4, 2.4, 2.4), cf * cfn(0, y + h * 0.3, 0), GOLD, PLAIN, BALL)
end
local function palace(f: Instance, o: Vector3)
	local mid = facing(o, -math.pi / 2, 160, 11); isle(mid.Position, 42, 25); disc(f, mid * cfn(0, 1, 0), 21, 2.4, rgb(222, 216, 208)); disc(f, mid * cfn(0, 3, 0), 17, 2.4, IVORY)
	for k = 0, 4 do part(f, v3(9, 1, 2.4), mid * cfn(0, 3.4 - k * 0.9, -17.5 - k * 2.2), rgb(222, 216, 208), PLAIN) end
	tower(f, mid * cfn(0, 4, 0), 11.5, 4, 8.4)
	for s = -1, 1, 2 do
		tower(f, mid * cfn(s * 27, 0, 2), 6, 2, 7.6)
		-- An arched bridge to each side tower
		for k = 0, 5 do
			local a, b = k / 6, (k + 1) / 6
			bar(f, (mid * cfn(s * (9 + a * 13), 10 + math.sin(a * math.pi) * 4, 0)).Position, (mid * cfn(s * (9 + b * 13), 10 + math.sin(b * math.pi) * 4, 0)).Position, 1.7, if k % 2 == 0 then CORAL else GOLD)
		end
		blossom(f, (mid * cfn(s * 17, 0, -19)).Position, 11, ROSE); pine(f, (mid * cfn(s * 33, 0, -13)).Position, 12)
	end
	for _, w in { { -25, 5, 33 }, { 0, 10, 41 }, { 23, 6, 34 } } do Kit.fall(f, mid * cfn(w[1], -28, -w[3] - 1.5), w[2], 29) end
	-- The wheel turns behind the palace; its bells always hang straight, and swing when the wind takes them.
	local hub, R, N, B = mid * cfn(0, 35, 13), 30, 28, 8; local rim, bells = {}, {}
	for i = 1, N do rim[i] = part(f, v3(TAU * R / N + 0.5, if i % 7 == 0 then 4.4 else 2.4, 1.6), hub, if i % 7 == 0 then JADE else GOLD, PLAIN) end
	for i = 1, B do bells[i] = { cup = part(f, v3(3.6, 4.4, 3.6), hub, rgb(196, 124, 66), PLAIN), lip = part(f, v3(4.6, 1, 4.6), hub, GOLD, PLAIN) }; glows(bells[i].lip, LAMP) end
	Life.move(hub.Position, 40, function(t, put)
		local turn = t * 0.07
		for i, p in rim do put(p, hub * ang(0, 0, turn + i / N * TAU) * cfn(0, R, 0)) end
		for i, b in bells do
			local a = turn + (i + 0.5) / B * TAU
			local cf = hub * cfn(-math.sin(a) * R, math.cos(a) * R, -1.6) * ang(0, 0, math.sin(t * 2.6 + i) * (0.05 + force * 0.28)) * cfn(0, -3.4, 0)
			put(b.cup, cf); put(b.lip, cf * cfn(0, -2.2, 0))
		end
	end)
	-- Stones that float between the garden and the palace, each on its own breath
	local steps = {}
	for i = 1, 7 do
		local p = o + at(-math.pi / 2 + math.sin(i * 1.7) * 0.06, 82 + i * 5.6, 0.4 + i * 1.6)
		steps[i] = { p = p, top = disc(f, cfn(p), 3.4 - i % 2 * 0.6, 1, rgb(122, 176, 96)), rock = disc(f, cfn(p), 2.5, 2.6, rgb(150, 156, 172)) }
	end
	Life.move(o + v3(0, 5, -105), 25, function(t, put)
		for i, s in steps do local cf = cfn(s.p + v3(0, math.sin(t * 0.8 + i * 1.3) * 0.5, 0)) * ang(0, 0, math.pi / 2); put(s.top, cf); put(s.rock, cf * cfn(-1.6, 0, 0)) end
	end)
end

---------------------------------------------------------------- South: the windmills
local function mill(f: Instance, foot: CFrame, h: number, i: number)
	for k = 0, 2 do disc(f, foot * cfn(0, h * (k + 0.5) / 3, 0), 5 - k * 0.9, h / 3 + 0.1, IVORY:Lerp(rgb(214, 196, 170), k % 2)) end
	for _, y in { 0.33, 0.67 } do disc(f, foot * cfn(0, h * y, 0), 5.3 - y * 2, 0.8, KITES[i]) end
	part(f, v3(3, 5, 1), foot * cfn(0, 2.5, -4.6), WOOD, M.Wood); glows(part(f, v3(1.6, 2.4, 0.6), foot * cfn(0, h * 0.5, -4), rgb(96, 130, 150), PLAIN), LAMP)
	for s = 0, 2 do disc(f, foot * cfn(0, h + 0.6 + s * 1.7, 0), 5.6 - s * 1.7, 1.8, KITES[i]:Lerp(BLACK, 0.12 - s * 0.06)) end
	local hub = foot * cfn(0, h - 2.5, -5.4); disc(f, hub * ang(math.pi / 2, 0, 0), 1.9, 2.4, GOLD); local arms = {}
	for k = 1, 5 do arms[k] = { spar = part(f, v3(0.6, 16, 0.6), hub, WOOD, PLAIN), sail = part(f, v3(5, 12, 0.3), hub, if k % 2 == 0 then IVORY else KITES[i], PLAIN) } end
	Life.move(hub.Position, 18, function(_, put)
		for k, a in arms do local cf = hub * ang(0, 0, blow * 0.75 + i + k / 5 * TAU); put(a.spar, cf * cfn(0, 8.4, -1)); put(a.sail, cf * cfn(2.6, 10, -1) * ang(0, 0.35, 0)) end
	end)
end
local function bridge(f: Instance, a: Vector3, b: Vector3, sag: number)
	local n = math.floor((b - a).Magnitude / 4.2); local side = (b - a).Unit:Cross(Vector3.yAxis).Unit
	local function p(k: number): Vector3 return a:Lerp(b, k / n) - v3(0, math.sin(k / n * math.pi) * sag, 0) end
	for k = 0, n - 1 do
		local p0, p1 = p(k), p(k + 1); part(f, v3(3.6, 0.4, 3), CFrame.lookAt(p0:Lerp(p1, 0.5), p1), rgb(176, 122, 78):Lerp(WOOD, k % 2 * 0.5), PLAIN)
		if k % 2 == 0 and k + 2 <= n then for s = -1, 1, 2 do bar(f, p0 + side * s * 1.9 + v3(0, 2.6, 0), p(k + 2) + side * s * 1.9 + v3(0, 2.6, 0), 0.3, rgb(226, 200, 150)) end end
	end
	for s = -1, 1, 2 do for _, e in { a, b } do part(f, v3(0.8, 4.4, 0.8), cfn(e + side * s * 1.9 + v3(0, 1.4, 0)), CORAL, PLAIN) end end
end
local function mills(f: Instance, o: Vector3)
	local spots = { { 0.74, 150, 9, 18, 29 }, { 0.4, 132, 3, 15, 24 }, { 0.02, 160, 13, 21, 33 }, { -0.38, 134, 4, 15, 25 }, { -0.76, 156, 11, 18, 31 } }
	local before: { any }? = nil
	for i, s in spots do
		local foot = facing(o, math.pi / 2 + s[1], s[2], s[3]); isle(foot.Position, s[4], 14 + s[4] * 0.5); mill(f, foot * cfn(0, -0.4, 2), s[5], i)
		blossom(f, (foot * cfn(-s[4] * 0.62, 0, -3)).Position, 9, if i % 2 == 0 then ROSE else rgb(250, 214, 226)); pine(f, (foot * cfn(s[4] * 0.6, 0, -4)).Position, 8)
		if before then local a, b = before.p :: Vector3, foot.Position; local way = (b - a).Unit; bridge(f, a + way * (before.r - 1) + v3(0, 0.4, 0), b - way * (s[4] - 1) + v3(0, 0.4, 0), 3) end
		before = { p = foot.Position, r = s[4] }
	end
	-- From the garden across to the second mill
	bridge(f, o + at(math.pi / 2 + 0.36, 79, 1.6), o + at(math.pi / 2 + 0.4, 118, 3.4), 2.6); local mid = facing(o, math.pi / 2 + 0.02, 160, 13)
	Kit.fall(f, mid * cfn(4, -28, -22.4), 6, 29)
end

---------------------------------------------------------------- East: the blossom tree
local function greatTree(f: Instance, o: Vector3, rng: Random)
	local foot = o + v3(130, 5, 0); local bark = rgb(112, 76, 64); local a = foot - v3(0, 3, 0)
	for k, s in { { 1, 9, -2, 13 }, { 0, 17, 1, 10.5 }, { -2, 25, 3, 8.5 } } do local b = foot + v3(s[1], s[2], s[3]); bar(f, a, b, s[4], bark:Lerp(WOOD, k * 0.2), M.Wood); a = b end
	for k = 0, 6 do bar(f, foot + at(k * 0.9, 4, 5), foot + at(k * 0.9 + 0.2, 15, -2), 3.6, bark, M.Wood) end
	-- The rope of a holy tree, with its paper
	disc(f, cfn(foot + v3(0.5, 9.5, -0.6)), 9.4, 1.8, rgb(232, 208, 150))
	for k = -2, 2 do part(f, v3(0.2, 4, 1.8), cfn(foot + v3(-9.2 + math.abs(k) * 0.9, 7, k * 3.4)), WHITE, PLAIN) end
	-- Boughs, and the blossom on them: dark below, bright above
	local far = {}
	for k = 0, 8 do
		local s = k / 9 * TAU + 0.2; local tip = foot + v3(math.cos(s) * 25, 31 + k % 3 * 4, math.sin(s) * 40); bar(f, foot + v3(-1, 19 + k % 3 * 3, 2), tip, 3.2, bark, M.Wood)
		for j = 1, 4 do
			local w = rng:NextNumber(13, 20); local p = tip + at(j * 1.6 + k, 8, j * 2.2 - 3)
			table.insert(far, { p = puff(f, v3(w, w * 0.62, w), cfn(p), rgb(232, 124, 170):Lerp(rgb(255, 206, 224), j / 4 - 0.15 + rng:NextNumber(0, 0.2))), at = p, k = k + j })
		end
	end
	for k = 1, 24 do
		local w, z = rng:NextNumber(15, 23), (k - 12.5) * 2.7; local p = foot + v3((k % 4 - 1.7) * 9, 44 - math.abs(z) * 0.18 + k % 3 * 2.6, z)
		puff(f, v3(w, w * 0.6, w), cfn(p), rgb(246, 156, 194):Lerp(rgb(255, 226, 236), k % 5 / 4.6))
	end
	Life.move(foot + v3(0, 34, 0), 55, function(t, put)
		for i, b in far do if i % 3 == 0 then put(b.p, cfn(b.at + v3(0, math.sin(t * 0.9 + b.k) * 0.5, math.sin(blow * 1.4 + b.k) * (0.3 + force) + force * 1.6))) end end
	end)
	-- Lanterns under the boughs, blown towards +z
	local list = {}
	for i = 1, 10 do
		local p = v3(rng:NextNumber(104, 118), 33 + i % 3 * 2, (i - 5.5) * 7.4); local c = if i % 3 == 0 then rgb(255, 232, 190) else CORAL
		list[i] = { at = o + p, cord = part(f, v3(0.2, 9, 0.2), cfn(o), WOOD, PLAIN), p = glows(part(f, v3(2.6, 3.2, 2.6), cfn(o), c, PLAIN), if i % 3 == 0 then LAMP else rgb(255, 120, 72)) }
	end
	Life.move(o + v3(108, 22, 0), 48, function(_, put)
		for i, l in list do
			local cf = cfn(l.at) * ang(-0.12 - force * 0.3 + math.sin(blow * 2.1 + i) * 0.14, 0, math.sin(blow * 1.3 + i) * 0.08)
			put(l.cord, cf * cfn(0, -4.5, 0)); put(l.p, cf * cfn(0, -10, 0))
		end
	end)
	-- The stand: three low steps
	local places = {}
	for row = 0, 2 do
		local r, y = 83 + row * 5.4, 1.2 + row * 1.9
		for k = -5, 5 do
			part(f, v3(r * 0.1, 4, 5.6), facing(o, k * 0.098, r, y - 2), rgb(214, 204, 192):Lerp(rgb(184, 172, 168), (k + row) % 2 * 0.6), PLAIN)
			if row == 0 then part(f, v3(r * 0.09, 1.1, 0.15), facing(o, k * 0.098, r - 2.9, y - 0.7), KITES[(k + 5) % 6 + 1], PLAIN) end
		end
		for k = 1, 7 do table.insert(places, facing(o, (k - 4 + row % 2 * 0.5) * 0.13 + rng:NextNumber(-0.015, 0.015), r, y)) end
	end
	People.crowd(f, places, rng)
end

---------------------------------------------------------------- West: what sails and flies
type Bit = { p: Part, cf: CFrame }
-- A junk that sails the clouds; it looks along -Z. Its sails show their broad side to the ring.
local function junk(f: Instance, s: number, sail: Color3, rich: boolean): { Bit }
	local bits: { Bit } = {}
	local function b(x: number, y: number, z: number, cf: CFrame, c: Color3): Part
		local p = part(f, v3(x, y, z) * s, cf, c, PLAIN); table.insert(bits, { p = p, cf = cf.Rotation + cf.Position * s })
		return p
	end
	local wood = rgb(142, 78, 58); b(9, 5, 26, cfn(0, 0, 0), wood); b(7.6, 4.4, 12, cfn(0, 2.2, -17) * ang(0.36, 0, 0), wood)
	b(8.4, 6, 11, cfn(0, 2.4, 16) * ang(-0.26, 0, 0), wood); b(5, 3, 30, cfn(0, -3.4, 0), wood:Lerp(BLACK, 0.3)); b(9.6, 0.9, 27, cfn(0, 2.4, 0), GOLD)
	b(7, 5, 8, cfn(0, 7.6, 16), IVORY); b(10, 1.2, 11.5, cfn(0, 10.6, 16), TEAL); b(6.4, 1.6, 7.5, cfn(0, 11.9, 16), JADE)
	glows(b(7.3, 2, 5, cfn(0, 7.8, 16), rgb(120, 160, 176)), LAMP)
	for i, m in (if rich then { { -14, 17, 0.8 }, { -1, 25, 1.15 }, { 11.5, 14, 0.6 } } else { { -10, 17, 0.9 }, { 4, 22, 1.1 } }) do
		b(0.9, m[2] + 4, 0.9, cfn(0, m[2] / 2 + 2, m[1]), WOOD)
		-- Battened sail: panels that widen and lean towards the top
		for k = 0, if rich then 3 else 1 do
			local n = if rich then 4 else 2; local h = (m[2] - 3) / n
			glows(b(0.5, h - 0.5, (10.5 + k * 2.4 / n * 2) * m[3], cfn(0.8, 6 + h * (k + 0.5), m[1] + 1.4 + k * 0.5) * ang(-0.06, 0, 0), sail:Lerp(WHITE, (k + i) % 2 * 0.16)), sail:Lerp(LAMP, 0.45))
		end
	end
	if rich then
		for k = -2, 2 do glows(b(2, 2.4, 2, cfn(4.9, -1.4, k * 5.4), rgb(255, 214, 140)), LAMP) end
		for k = -1, 1, 2 do b(12, 0.5, 5, cfn(k * 9, -1, 4) * ang(0, k * 0.3, k * 0.12), sail) end
	end
	return bits
end
local function ships(f: Instance, o: Vector3)
	-- x, height, size, studs a second, where it starts, how far it sails; it rises from the clouds and sinks into them again
	for i, s in { { -142, 6, 1.25, 6.5, 0.36, 470 }, { -218, 14, 0.75, 4.5, 0.72, 560 }, { -270, 48, 0.8, 3.4, 0.3, 600 } } do
		local bits = junk(f, s[3], if i == 1 then CORAL else KITES[i + 1], i == 1)
		local wheel = if i == 1 then { part(f, v3(1.2, 12, 0.5), cfn(o), GOLD, PLAIN), part(f, v3(1.2, 12, 0.5), cfn(o), GOLD, PLAIN) } else {}
		Life.move(o + v3(s[1], s[2], 0), s[6] / 2 + 30, function(t, put)
			local k = (s[5] + t * s[4] / s[6]) % 1; local deep = (1 - smooth(0, 0.13, k)) + smooth(0.87, 1, k)
			local cf = cfn(o + v3(s[1], s[2] - deep * (s[2] + 78) + math.sin(t * 0.5 + i) * 1.4, (k - 0.5) * s[6])) * ang((smooth(0.87, 1, k) - 1 + smooth(0, 0.13, k)) * -0.22, math.pi, math.sin(t * 0.4 + i) * 0.04)
			for _, b in bits do put(b.p, cf * b.cf) end
			for n, w in wheel do put(w, cf * cfn(0, 0, 28) * ang(0, 0, t * 2.4 + n * math.pi / 2)) end
		end)
	end
end
-- The koi: a kite as long as a street, swimming on the wind
local function koi(f: Instance, o: Vector3)
	local LONG, STEP, RED = 20, 4.4, rgb(244, 104, 56)
	local ribs = {}
	for i = 1, LONG do
		local s = 9.5 * math.min(1, 0.72 + i * 0.09) * (1 - smooth(5, LONG + 1, i) * 0.84); local c = if i % 7 < 3 then RED else IVORY
		ribs[i] = { body = glows(part(f, v3(s * 0.8, s, STEP + 0.5), cfn(o), c, PLAIN), if c == RED then rgb(236, 84, 52) else rgb(216, 156, 100)), fin = part(f, v3(0.4, if i > 3 and i < 12 then 4.6 else 1.6, STEP), cfn(o), rgb(255, 176, 92), PLAIN), s = s }
	end
	local tail: { Part }, head: { Bit } = {}, {}
	for i = 1, 8 do tail[i] = part(f, v3(0.4, 5.4 - math.abs((i - 1) // 2 - 1.2) * 0.9, 5), cfn(o), if i % 2 == 0 then RED else rgb(255, 196, 120), PLAIN) end
	local function h(x: number, y: number, z: number, cf: CFrame, c: Color3) table.insert(head, { p = part(f, v3(x, y, z), cfn(o), c, PLAIN), cf = cf }) end
	h(7, 7, 5.4, cfn(0, 0, -1), RED); h(5, 4.8, 3.4, cfn(0, -0.6, -4.6), IVORY)
	for s = -1, 1, 2 do
		h(0.6, 2.6, 2.6, cfn(s * 3.6, 1.2, -2), WHITE); h(0.6, 1.4, 1.4, cfn(s * 3.8, 1.2, -2.3), rgb(40, 34, 48))
		h(0.4, 0.4, 5, cfn(s * 2.6, -2.6, -5) * ang(0.5, s * 0.6, 0), GOLD); h(8, 0.4, 5, cfn(s * 7, -2.6, 5) * ang(0, s * 0.5, s * -0.3), rgb(255, 176, 92))
	end
	local function place(s: number): Vector3
		local a = s / 92
		return o + v3(-196 + math.cos(a) * 38, 50 + math.sin(a * 3) * 6 + math.sin(s * 0.09) * 2.6, math.sin(a) * 96)
	end
	local s, last = 40, 0
	Life.move(o + v3(-196, 46, 0), 125, function(t, put)
		s += math.clamp(t - last, 0, 0.2) * (7 + force * 5); last = t
		local function spot(b: number, k: number): Vector3 return place(b) + v3(math.sin(t * 1.6 - k * 0.42) * k * 0.13, math.sin(t * 1.3 - k * 0.42) * k * 0.13, 0) end
		local cf = CFrame.lookAt(place(s), place(s + 4))
		for _, b in head do put(b.p, cf * b.cf) end
		for i, r in ribs do
			local c = CFrame.lookAt(spot(s - i * STEP, i), spot(s - (i - 1) * STEP, i - 1)); put(r.body, c); put(r.fin, c * cfn(0, r.s / 2 + r.fin.Size.Y / 2 - 0.3, 0) * ang(0.2, 0, 0))
			if i == LONG then
				for k, p in tail do
					local n, side = (k - 1) // 2, if k % 2 == 0 then 1 else -1
					put(p, c * cfn(0, side * (1.6 + n * 2.1), 4 + n * 4.2) * ang(side * -0.42 + math.sin(t * 2.4 - n * 0.8) * 0.16, math.sin(t * 2 - n) * 0.2, 0))
				end
			end
		end
	end)
end
-- Cranes: now and then a flock crosses, west and east in turn.
local function cranes(f: Instance, o: Vector3)
	local birds = {}
	for i = 1, 7 do birds[i] = { body = part(f, v3(0.9, 0.8, 7), cfn(o - v3(0, 60, 0)), WHITE, PLAIN), l = part(f, v3(6.4, 0.25, 2.3), cfn(o - v3(0, 60, 0)), WHITE, PLAIN), r = part(f, v3(6.4, 0.25, 2.3), cfn(o - v3(0, 60, 0)), WHITE, PLAIN) } end
	Life.move(o, 400, function(t, put)
		local n, k = t // 31, t % 31 / 17
		if k > 1.05 then return end
		local x = if n % 2 == 0 then -174 else 198 -- clear of the junks, the mills and the tree
		for i, b in birds do
			local row = i // 2
			local p = o + v3(x + (if i % 2 == 0 then 1 else -1) * row * 11, 24 + row * 4 + math.sin(t * 0.7 + i) * 1.6 - (smooth(0.86, 1, k) + 1 - smooth(0, 0.14, k)) * 60, (k - 0.5) * 520 - row * 11)
			local cf = cfn(p) * ang(0, math.pi, 0); local flap = math.sin(t * 5.4 - row * 0.7) * 0.55 + 0.1; put(b.body, cf)
			put(b.r, cf * cfn(0.4, 0.3, 0) * ang(0, 0, flap) * cfn(3.1, 0, 0)); put(b.l, cf * cfn(-0.4, 0.3, 0) * ang(0, 0, -flap) * cfn(-3.1, 0, 0))
		end
	end)
end

---------------------------------------------------------------- Kites, ribbons, clouds
-- foot: the peg that holds the line; far: its length; high, wide: the angle above the land and out of the wind
local function kite(f: Instance, o: Vector3, foot: Vector3, far: number, high: number, wide: number, i: number)
	local c, c2 = KITES[i % 6 + 1], KITES[(i + 2) % 6 + 1]; local swallow = i % 3 == 0; local line = part(f, v3(0.14, 0.14, far), cfn(foot), rgb(240, 236, 226), PLAIN)
	local a = glows(part(f, if swallow then v3(6.4, 2.6, 0.3) else v3(6, 6, 0.3), cfn(foot), c, PLAIN), c)
	local b = glows(part(f, if swallow then v3(6.4, 2.6, 0.3) else v3(3, 3, 0.5), cfn(foot), if swallow then c else IVORY, PLAIN), if swallow then c else rgb(240, 196, 124))
	local tail = {}
	for k = 1, 3 do tail[k] = part(f, v3(1.3 - k * 0.15, 0.2, 3.4), cfn(foot), if k % 2 == 0 then IVORY else c2, PLAIN) end
	Life.move(foot + v3(0, far * 0.5, far * 0.5), far * 0.6, function(t, put)
		local turn = smooth(0, 1, (t - looped - i % 5 * 0.12) / 2.4) * TAU; local w = wide + math.sin(blow * 0.7 + i) * 0.1 + math.sin(turn) * 0.24
		local h = high + math.sin(blow * 0.9 + i * 2) * 0.05 - force * 0.07 + (1 - math.cos(turn)) * 0.1
		local out = v3(math.sin(w) * math.cos(h), math.sin(h), math.cos(w) * math.cos(h)); local p = foot + out * far; put(line, CFrame.lookAt(foot + out * far / 2, p))
		-- Half turned to the ring, so that its shape shows
		local cf = CFrame.lookAt(p, (o + v3(0, 8, 0)):Lerp(foot, 0.35)) * ang(0, 0, math.sin(blow * 1.7 + i) * 0.22 + turn)
		if swallow then
			put(a, cf * cfn(-2.8, 0.6, 0) * ang(0, 0.2, -0.36)); put(b, cf * cfn(2.8, 0.6, 0) * ang(0, -0.2, 0.36))
		else
			put(a, cf * ang(0, 0, math.pi / 4)); put(b, cf * ang(0, 0, math.pi / 4))
		end
		local q = (cf * cfn(0, if swallow then -0.6 else -4, 0)).Position
		for k, s in tail do local to = q + v3(math.sin(blow * 3 - k * 0.9 + i) * 0.9, math.sin(blow * 2.6 - k + i) * 0.7 - 1.3 + force * 0.6, 2.9); put(s, CFrame.lookAt(q:Lerp(to, 0.5), to)); q = to end
	end)
end
-- A thin pole with a long ribbon that streams towards +z
local function ribbon(f: Instance, foot: Vector3, h: number, i: number)
	part(f, v3(0.4, h, 0.4), cfn(foot + v3(0, h / 2, 0)), IVORY, PLAIN); part(f, v3(1, 1, 1), cfn(foot + v3(0, h, 0)), GOLD, PLAIN, BALL); local cloth = {}
	for k = 1, 4 do cloth[k] = part(f, v3(0.16, 2 - k * 0.28, 3), cfn(foot), KITES[i % 6 + 1]:Lerp(WHITE, k * 0.13), PLAIN) end
	Life.move(foot + v3(0, h, 5), 10, function(_, put)
		local cf = cfn(foot + v3(0, h - 1.4, 0)) * ang(0, math.pi, 0)
		for k, p in cloth do
			cf *= ang(math.sin(blow * 3 - k + i) * 0.13 - 0.16 + math.min(force, 1) * 0.15, math.sin(blow * 3.8 - k * 1.1 + i) * 0.3, 0) * cfn(0, 0, -1.4); put(p, cf)
			cf *= cfn(0, 0, -1.4)
		end
	end)
end
local function clouds(f: Instance, o: Vector3, rng: Random)
	local all: { { p: Part, k: number } } = {}
	local function cloud(size: Vector3, p: Vector3, k: number): Part
		local c = puff(f, size, cfn(o + p), WHITE); table.insert(all, { p = c, k = k })
		return c
	end
	table.insert(all, { p = disc(f, cfn(o - v3(0, 26, 0)), 900, 4, WHITE), k = 0.5 })
	-- Banks that drift with the wind and sink away at the far end
	for g = 1, 4 do
		local list = {}
		for i = 1, 8 do
			local w = rng:NextNumber(60, 110); local x = ((g - 2.5) * 8 + (i - 4.5)) * 20 + rng:NextNumber(-9, 9)
			list[i] = { p = cloud(v3(w, w * rng:NextNumber(0.24, 0.34), w * 1.3), v3(x, -26, 0), rng:NextNumber()), x = x, y = if math.abs(x) > 130 then -13 else -25, from = rng:NextNumber(), pace = rng:NextNumber(0.8, 1.25) }
		end
		Life.move(o + v3((g - 2.5) * 160, -20, 0), 420, function(t, put)
			for _, c in list do local k = (c.from + t * 0.0045 * c.pace) % 1; put(c.p, cfn(o + v3(c.x, c.y - (smooth(0.9, 1, k) + 1 - smooth(0, 0.1, k)) * 22, (k - 0.5) * 860))) end
		end)
	end
	-- A rolling edge of cloud all round, and towers of it on the horizon
	for i = 1, 44 do local w = rng:NextNumber(50, 92); cloud(v3(w * 1.4, w * 0.6, w * 1.4), at(i / 44 * TAU, 262 + i % 3 * 48, -14 + i % 3 * 3), rng:NextNumber(0.2, 0.9)) end
	for i, a in { 0.66, 2.35, 3.7, 4.2, 5.35 } do
		local tall = 5 + i % 3 * 2
		for k = 1, 15 do
			local up = k // 3 / tall; local w = rng:NextNumber(46, 66) * (1.1 - up * 0.6); local side = at(k * 2.1, 52 * (1 - up * 0.8), rng:NextNumber(-9, 9))
			cloud(v3(w * 1.2, w * 0.86, w * 1.2), at(a, 400, up * tall * 13 - 4) + side, math.min(1, 0.25 + up * 0.9))
		end
	end
	local own: { Color3 } = {}
	Life.on("round", function(info)
		local to = SEA[math.clamp(info.round or 1, 1, 3)]
		for i, c in all do own[i] = to[2]:Lerp(to[1], c.k); c.p.Color = own[i] end
	end)
	-- Round 2: a soft glow deep in one bank, far off. Round 3: a falling star.
	local star = part(f, v3(0.7, 0.7, 16), cfn(o - v3(0, 60, 0)), rgb(255, 244, 220), NEON); local due, began, which = 12, -9, 1
	Life.move(o, 1e4, function(t, put)
		if hour == 1 then return end
		if t > due then due = t + rng:NextNumber(17, 26); began = t; which = rng:NextInteger(35, #all) end
		local u = t - began
		if u > 1.6 then return end
		if hour == 2 then
			local c = all[which]; c.p.Color = own[which]:Lerp(rgb(236, 226, 255), math.max(0, math.sin(u / 1.5 * math.pi)) * (0.55 + math.sin(u * 17) * 0.2))
		else
			local a = 3.4 + which * 0.05; local p = o + at(a, 330, 128 - u * 34) + v3(0, 0, u * 70)
			put(star, if u > 1.45 then cfn(o - v3(0, 60, 0)) else CFrame.lookAt(p, p + v3(0, -34, 70)))
		end
	end)
end
-- Pillars of rock that stand out of the clouds, far off
local function peaks(f: Instance, o: Vector3, rng: Random)
	for i = 1, 15 do
		local a = i / 15 * TAU + rng:NextNumber(-0.12, 0.12)
		if math.abs(a - math.pi) < 0.5 then continue end -- the west stays open for the sun
		local p, h, w = o + at(a, rng:NextNumber(225, 330), -28), rng:NextNumber(52, 118), rng:NextNumber(15, 26)
		for k = 0, 2 do
			local s = 1 - k * 0.24
			part(f, v3(w * s, h * (0.55 + k * 0.225), w * s * 0.9), cfn(p + v3(k * 2, h * (0.55 + k * 0.225) / 2, k)) * ang(0, i + k * 0.5, 0), rgb(126, 146, 172):Lerp(rgb(160, 172, 190), k / 2), M.Slate)
			puff(f, v3(w * s * 1.25, w * 0.42, w * s * 1.2), cfn(p + v3(k * 2, h * (0.55 + k * 0.225), k)), rgb(96, 158, 124))
		end
	end
end
-- A white ring to walk through, at each corner of the garden
local function moongate(f: Instance, cf: CFrame)
	for k = 0, 15 do
		local a = k / 16 * TAU
		if math.abs(a - math.pi) > 0.5 then part(f, v3(3.6, 2, 2.4), cf * cfn(0, 7, 0) * ang(0, 0, a) * cfn(0, 7.6, 0), IVORY, PLAIN) end
	end
	for s = -1, 1, 2 do part(f, v3(6, 7, 2), cf * cfn(s * 10.4, 3, 0), IVORY, PLAIN); part(f, v3(7, 1, 3.4), cf * cfn(s * 10.6, 6.8, 0), TEAL, PLAIN) end
	for k = -1, 1 do part(f, v3(5.4, 0.9, 4.4), cf * cfn(k * 4.6, 16.4 - math.abs(k) * 1.1, 0) * ang(0, 0, k * -0.42), TEAL, PLAIN) end
end

---------------------------------------------------------------- All of it
return function(o: Vector3, f: Instance): Vector3?
	Scene.light(HOURS[1]); Life.begin(); Life.hours(HOURS); table.clear(lit)
	hour = 1; local rng = Random.new(5)
	-- The garden, and the headland in the east on which the tree stands
	local function height(x: number, z: number, r: number): number
		local head = 1 - smooth(0.42, 0.78, math.abs(math.atan2(z, x))); local shore = 82 + math.noise(x * 0.04, z * 0.04, 9) * 12 + head * 84
		if r > shore then return -99 end
		return smooth(64, 78, r) * 1.1 * (0.7 + math.noise(x * 0.06, z * 0.06, 1)) + smooth(98, 122, r) * 5
	end
	Kit.paint(o, f, { from = 60, side = 88, depth = 9, height = height, top = function(x, z) return if math.noise(x * 0.05, z * 0.05, 3) > 0.12 then M.LeafyGrass else M.Grass end })
	for k = 0, 4 do add("cylinder", cfn(o - v3(0, 28 + k * 13, 0)), 14, 80 - k * 15, if k % 2 == 0 then M.Slate else M.Rock) end
	Kit.rim(f, o, 62.5, rgb(222, 212, 198), PLAIN, function() return rgb(70, 160, 152) end)
	palace(f, o); mills(f, o); greatTree(f, o, rng); ships(f, o); koi(f, o); cranes(f, o); peaks(f, o, rng); clouds(f, o, rng)
	for i = 0, 3 do local a = math.pi / 4 + i * math.pi / 2 + (if i == 0 then 0.12 elseif i == 3 then -0.12 else 0); moongate(f, facing(o, a, 79, 0.8)) end
	-- Shrubs, stones and stone lamps along the edge, all low
	for i = 1, 34 do
		local a = i / 34 * TAU; local p = o + at(a, rng:NextNumber(68, 74), 0.6)
		if i % 4 == 0 then
			part(f, v3(1.1, 2.4, 1.1), cfn(p + v3(0, 1, 0)), rgb(186, 182, 178), PLAIN); glows(part(f, v3(1.7, 1.3, 1.7), cfn(p + v3(0, 2.7, 0)), rgb(236, 226, 200), PLAIN), LAMP)
			part(f, v3(2.9, 0.6, 2.9), cfn(p + v3(0, 3.6, 0)), rgb(150, 150, 156), PLAIN)
		else
			local w = rng:NextNumber(3, 5.4); puff(f, v3(w, w * 0.62, w), cfn(p), if i % 4 == 1 then ROSE elseif i % 4 == 2 then rgb(92, 160, 92) else rgb(250, 226, 236))
			if i % 4 == 2 then part(f, v3(2.4, 1.6, 2), cfn(p + at(a + 1.5, 3)) * ang(0.2, i, 0.1), rgb(170, 172, 180), M.Slate) end
		end
	end
	for i = 1, 9 do local a = i / 9 * TAU + 0.26; ribbon(f, o + at(a, 77, 0), 13 + i % 3 * 2, i) end
	-- Kites: before the tree, on both sides of the palace, by the mills and over the western edge
	for i, k in { { 79, -62, 62, 0.44, 0 }, { 77, -47, 76, 0.6, 0 }, { 77, 22, 60, 0.46, 0.05 }, { -27, -130, 50, 0.5, -0.5 }, { 33, -132, 54, 0.46, 0.5 }, { -78, -40, 58, 0.55, -0.3 }, { -76, -12, 70, 0.6, -0.4 }, { -80, 6, 52, 0.5, -0.15 }, { -30, 76, 66, 0.66, -0.2 }, { 22, 78, 72, 0.6, 0.25 } } do
		local foot = o + v3(k[1], if k[2] < -100 then 14 else 4, k[2])
		part(f, v3(0.7, 4, 0.7), cfn(foot - v3(0, 1.6, 0)), CORAL, PLAIN); kite(f, o, foot, k[3], k[4], k[5], i)
	end
	weather(f, o)
	return o + v3(0, -4, -122)
end
