--!strict
-- The Crossing: where four lands meet, twice as wide as the other arenas. Each quarter has its own weather.
--   +x +z  fire: a horned volcano over a lake of lava, forges on its flanks, an eruption every half minute
--   -x +z  water: a bay of great falls below a blue palace; a junk, and a shower that leaves a rainbow
--   -x -z  earth: the oldest tree between two stone guardians; a hill that is a turtle walks past them
--   +x -z  air: a white tower and windmills on islands over a sea of cloud; a sky ship, streaming carp
-- On the four borders stand the grand gates with the crowd. A sky whale swims round it all once a minute.
-- A round is long here, so the day passes by itself: morning, noon, gold, sunset, dusk.
local Lighting = game:GetService("Lighting")
local Kit = require(script.Parent.Kit)
local Life = require(script.Parent.Life)
local Quality = require(script.Parent.Parent.Parent.fx.Quality)
local Scene, part, smoke, at, facing, add, smooth, rgb = Kit.Scene, Kit.part, Kit.smoke, Kit.at, Kit.facing, Kit.add, Kit.smooth, Kit.rgb
local M, BALL, TUBE, WHITE, BLACK, GOLD, WOOD, STONE, TAU = Kit.M, Kit.BALL, Kit.TUBE, Kit.WHITE, Kit.BLACK, Kit.GOLD, Kit.WOOD, Kit.STONE, Kit.TAU
local TINT = Scene.TINT
local ang, cfn, v3 = CFrame.Angles, CFrame.new, Vector3.new
local LAVA, LAMP = rgb(232, 84, 20), rgb(255, 196, 104)
local BODY = { rgb(176, 46, 38), rgb(40, 104, 156), rgb(96, 128, 66), rgb(200, 210, 226) } -- the colour of each land's buildings
local FIRE, WATER, EARTH, AIR = math.pi * 0.25, math.pi * 0.75, math.pi * 1.25, math.pi * 1.75 -- the middle of each quarter

local HOURS: { Scene.Light } = {
	{ clock = 8.6, bright = 2.1, expose = 0, ambient = rgb(126, 122, 132), outdoor = rgb(146, 146, 158), air = rgb(255, 226, 196), decay = rgb(176, 178, 204), haze = 1.5, density = 0.28, glare = 0.3, tint = rgb(255, 249, 238), sat = 0.1, contrast = 0.09 },
	{ clock = 13, bright = 2.2, expose = -0.04, ambient = rgb(122, 122, 134), outdoor = rgb(142, 146, 160), air = rgb(200, 226, 246), decay = rgb(140, 176, 212), haze = 1.2, density = 0.26, glare = 0.1, tint = rgb(255, 252, 244), sat = 0.12, contrast = 0.09 },
	{ clock = 16.6, bright = 2.1, expose = 0, ambient = rgb(130, 118, 116), outdoor = rgb(154, 138, 130), air = rgb(255, 214, 156), decay = rgb(208, 140, 104), haze = 1.6, density = 0.28, glare = 0.4, tint = rgb(255, 246, 228), sat = 0.12, contrast = 0.1 },
	{ clock = 17.6, bright = 2, expose = 0.12, ambient = rgb(144, 122, 126), outdoor = rgb(166, 140, 144), air = rgb(255, 158, 118), decay = rgb(178, 72, 92), haze = 1.9, density = 0.29, glare = 0.5, tint = rgb(255, 243, 232), sat = 0.12, contrast = 0.1 },
	{ clock = 18.6, bright = 1.8, expose = 0.12, ambient = rgb(128, 120, 146), outdoor = rgb(146, 138, 174), air = rgb(84, 80, 136), decay = rgb(66, 40, 92), haze = 1.4, density = 0.26, glare = 0, tint = rgb(252, 244, 240), sat = 0.14, contrast = 0.12 },
}
local LONG = 440 -- seconds from morning to dusk

---------------------------------------------------------------- Land
local function land(x: number, z: number): number
	local a = math.atan2(z, x) + math.noise(x * 0.014, z * 0.014, 5) * 0.3
	return math.floor(a / (math.pi / 2)) % 4 + 1
end
-- How far aside of the nearest border this place lies.
local function aside(x: number, z: number): number return math.min(math.abs(x), math.abs(z)) end
local PEAKS = { { 1.55, 288, 104, 62 }, { 1.67, 276, 70, 48 }, { 1.78, 292, 128, 74 }, { 1.9, 280, 84, 52 }, { 1.99, 292, 104, 60 } } -- angle in half turns, distance, height, foot
local function height(x: number, z: number, r: number): number
	local which = land(x, z)
	local n = math.noise(x * 0.02, z * 0.02, 3)
	local far = smooth(210, 280, r) * (16 + 60 * math.abs(math.noise(x * 0.013, z * 0.013, 8)))
	local h
	if which == 1 then h = 0.4 - smooth(125, 131, r) * 4.4 + smooth(148, 156, r) * 7 + smooth(156, 220, r) * (12 + n * 16) + far * 0.6
	elseif which == 2 then h = 0.4 - smooth(130, 144, r) * 12 + smooth(214, 270, r) * 30 + far
	elseif which == 3 then -- a wide meadow, then cut steps
		local s = (r + n * 26 - 176) / 20
		h = if s < 0 then 0.6 else 0.6 + math.min(5, math.floor(s) + smooth(0, 0.25, s % 1)) * 10
	else
		h = 0.4 - smooth(131, 150, r) * 20
		for _, p in PEAKS do
			local off = v3(x, 0, z) - at(p[1] * math.pi, p[2])
			local d = off.Magnitude / p[4] * (1 + math.abs(math.noise(math.atan2(off.Z, off.X) * 2.2, p[2])) * 0.7)
			if d < 1 then h = math.max(h, p[3] * (1 - d) ^ 1.15 - 8 + n * 8) end
		end
	end
	-- Level ground on the borders, for the gates and the stands
	local flat = 1 - smooth(34, 50, aside(x, z))
	return h + (0.6 + smooth(168, 260, r) * 26 - h) * flat
end
local function top(x: number, z: number, h: number): Enum.Material
	local which, n, side = land(x, z), math.noise(x * 0.05, z * 0.05, 3), aside(x, z)
	if side < 11 then return M.Limestone end
	if which == 1 then return if side < 40 and n > 0.1 then M.Ground else M.Basalt
	elseif which == 2 then return if h < 3 then M.Sand else M.LeafyGrass
	elseif which == 3 then return if (h - 0.6) % 10 > 0.6 and (h - 0.6) % 10 < 9 then (if h // 10 % 2 == 0 then M.Limestone else M.Sandstone) else M.Grass end
	return if h > 16 + n * 14 then M.Snow elseif h < 2 and side < 44 then M.Grass else M.Slate
end

---------------------------------------------------------------- Tools
type Box = { any } -- size, frame, colour, material?, shape?
-- Many parts carried by one frame.
local function bundle(f: Instance, list: { Box }): (Life.Put, CFrame) -> ()
	local parts: { Part } = {}
	for i, b in list do parts[i] = part(f, b[1], b[2], b[3], b[4] or M.SmoothPlastic, b[5]) end
	return function(put, cf) for i, p in parts do put(p, cf * list[i][2]) end end
end
local function stand(f: Instance, cf: CFrame, list: { Box })
	for _, b in list do part(f, b[1], cf * b[2], b[3], b[4] or M.SmoothPlastic, b[5]) end
end
local function unseen(f: Instance, size: Vector3, cf: CFrame): Part
	local p = part(f, size, cf, BLACK, M.SmoothPlastic)
	p.Transparency = 1
	return p
end
local function band(host: Part, a: Vector3, b: Vector3, wide: number, color: Color3, clear: number): Beam
	local p, q = Instance.new("Attachment"), Instance.new("Attachment")
	p.Position, q.Position = a, b
	p.Parent, q.Parent = host, host
	local e = Instance.new("Beam")
	e.Attachment0, e.Attachment1, e.FaceCamera, e.Segments = p, q, true, 1
	e.Width0, e.Width1, e.Color, e.Transparency = wide, wide, ColorSequence.new(color), NumberSequence.new(clear)
	e.Parent = host
	return e
end
local function flows(e: Beam, length: number, speed: number)
	e.Texture, e.TextureMode, e.TextureLength, e.TextureSpeed = "rbxasset://textures/particles/smoke_main.dds", Enum.TextureMode.Wrap, length, speed
end
-- A roof with deep eaves whose corners turn up. cf is the middle of its lower edge.
local function roof(f: Instance, cf: CFrame, w: number, h: number, color: Color3)
	part(f, v3(w, 0.8, w), cf * cfn(0, 0.3, 0), color:Lerp(BLACK, 0.3), M.SmoothPlastic)
	part(f, v3(w * 0.78, h * 0.55, w * 0.78), cf * cfn(0, h * 0.32 + 0.4, 0), color, M.SmoothPlastic)
	part(f, v3(w * 0.5, h * 0.5, w * 0.5), cf * cfn(0, h * 0.75 + 0.4, 0), color:Lerp(WHITE, 0.08), M.SmoothPlastic)
	for sx = -1, 1, 2 do part(f, v3(w * 0.2, 0.7, w * 0.2), cf * cfn(sx * w * 0.49, 1.1, -w * 0.49) * ang(0.35, 0, sx * 0.35), GOLD, M.SmoothPlastic) end
end
local function pagoda(f: Instance, cf: CFrame, w: number, floors: number, wall: Color3, tiles: Color3, glow: Color3): number
	part(f, v3(w * 1.5, 4, w * 1.5), cf * cfn(0, -0.8, 0), STONE:Lerp(BLACK, 0.25), M.Slate)
	local y = 1.2
	for k = 0, floors - 1 do
		local s = w * (1 - k * 0.17)
		local h = s * 0.42
		part(f, v3(s, h, s), cf * cfn(0, y + h / 2, 0), wall, M.SmoothPlastic)
		for x = -1, 1, 2 do part(f, v3(s * 0.24, h * 0.55, 0.4), cf * cfn(x * s * 0.24, y + h * 0.5, -s / 2 - 0.1), glow, M.Neon) end
		roof(f, cf * cfn(0, y + h, 0), s * 1.45, s * 0.26, tiles)
		y += h + s * 0.24
	end
	part(f, v3(0.8, w * 0.4, 0.8), cf * cfn(0, y + w * 0.18, 0), GOLD, M.Metal)
	part(f, v3(1, 1, 1) * w * 0.12, cf * cfn(0, y + w * 0.4, 0), glow, M.Neon, BALL)
	return y
end

---------------------------------------------------------------- Fire
local function fire(f: Instance, o: Vector3, rng: Random)
	local TALL, FAR = 68, 240
	local peak = o + at(FIRE, FAR)
	local function radius(y: number): number return 15 + 86 * (1 - math.clamp(y / TALL, 0, 1)) ^ 1.5 end
	for y = 0, TALL - 5, 5 do add("cylinder", cfn(peak + v3(0, y + 1, 0)), 7, radius(y + 2), M.Basalt) end
	local face = CFrame.lookAt(peak, o)
	-- Horns of black glass round the crater, open towards the ring
	for i, s in { -2.5, -1.75, -1.05, 1.05, 1.75, 2.5 } do
		local long = 15 + i * 7 % 9
		part(f, v3(8, long, 8), face * ang(0, s, 0) * cfn(0, TALL + long * 0.24, -13) * ang(-0.34, 0.5, 0), rgb(58, 44, 54), M.Basalt)
		part(f, v3(5, long * 0.7, 5), face * ang(0, s, 0) * cfn(0, TALL + long * 0.72, -16.5) * ang(-0.12, 0.2, 0), rgb(76, 54, 62), M.Basalt)
	end
	for i, s in { -0.5, 0.02, 0.56 } do
		local wide = if i == 2 then 8 else 4.6
		local points = {}
		for k = 0, 8 do
			local y = (TALL - 1) * (1 - k / 8) ^ 1.3 + 3
			points[k + 1] = (face * ang(0, s + math.sin(k * 1.1 + i) * 0.12, 0) * cfn(0, y, -radius(y - 2) - 0.6)).Position
		end
		for k = 1, 8 do
			local a, b = points[k], points[k + 1]
			local bed = part(f, v3(wide, wide * 0.4, (b - a).Magnitude + wide * 0.5), CFrame.lookAt(a:Lerp(b, 0.5), b), LAVA, M.Neon)
			if k % 2 == 1 then
				local flow = band(bed, v3(0, wide * 0.4, bed.Size.Z * 0.5), v3(0, wide * 0.4, -bed.Size.Z * (if k < 8 then 1.4 else 0.5)), wide * 1.2, rgb(255, 188, 76), 0.1)
				flows(flow, wide * 2.4, 0.4)
				flow.LightEmission, flow.LightInfluence = 0.35, 0
			end
		end
	end
	-- The lake: glowing plates, and crusts drifting over them
	for k = 0, 10 do
		local a = 0.34 + k / 10 * 0.9
		part(f, v3(17, 1, 24), facing(o, a, 139, -0.7 - k % 2 * 0.1), LAVA:Lerp(rgb(255, 132, 40), k % 3 * 0.3), M.Neon)
		part(f, v3(rng:NextNumber(7, 14), 2, rng:NextNumber(3, 6)), facing(o, a + 0.04, 150, 0) * ang(0, rng:NextNumber(-0.4, 0.4), 0), rgb(62, 48, 52), M.Basalt)
	end
	local crust = {}
	for i = 1, Quality.n(6) do crust[i] = part(f, v3(0.8, 4 + i % 3 * 2, 4 + i % 4), cfn(o), rgb(60, 46, 50), M.Basalt, TUBE) end
	Life.move(o + at(FIRE, 138), 66, function(t, put)
		for i, p in crust do
			local k = (i / #crust + t * 0.006) % 1
			put(p, cfn(o + at(0.32 + k * 0.94, 132 + i * 5 % 13, -0.2 - (1 - smooth(0, 0.06, k) + smooth(0.94, 1, k)) * 1.5)) * ang(0, i + t * 0.04, math.pi / 2))
		end
	end)
	-- Pillars of basalt on the far shore, low in the middle
	for i = 0, 25 do
		local a = 0.3 + i / 25 * 0.96
		local h = 4 + math.abs(a - FIRE) * 26 + rng:NextNumber(0, 5)
		part(f, v3(h, 6, 6), cfn(o + at(a, 155 + i % 3 * 4, h / 2 - 1)) * ang(0, 0, math.pi / 2), rgb(74, 58, 64):Lerp(rgb(104, 76, 74), i % 4 / 4), M.Basalt, TUBE)
	end
	for _, s in { -0.36, 0.36 } do
		local q = at(FIRE + s, 178)
		local hall = facing(o, FIRE + s, 178, math.max(2, height(q.X, q.Z, 178)))
		pagoda(f, hall, 17, 3, BODY[1], rgb(62, 46, 58), LAMP)
		part(f, v3(20, 5, 5), hall * cfn(-15, 8, 6) * ang(0, 0, math.pi / 2), rgb(96, 70, 66), M.Basalt, TUBE) -- the forge's chimney
		part(f, v3(1, 3.6, 3.6), hall * cfn(-15, 18.2, 6) * ang(0, 0, math.pi / 2), LAMP, M.Neon, TUBE)
	end
	for _, a in { 0.32, 0.6, 0.97, 1.25 } do
		local p = o + at(a, 127)
		part(f, v3(1.8, 4.4, 1.8), cfn(p + v3(0, 2, 0)), rgb(70, 56, 58), M.Basalt)
		part(f, v3(0.9, 4.6, 4.6), cfn(p + v3(0, 4.4, 0)) * ang(0, 0, math.pi / 2), GOLD, M.Metal, TUBE)
		Kit.flame(f, p + v3(0, 5, 0), 6)
	end
	-- Smoke, embers in the air of this quarter, and the eruption
	local mouth = unseen(f, Vector3.one, cfn(peak + v3(0, TALL + 6, 0)))
	smoke(mouth, "smoke_main.dds", rgb(255, 150, 90), rgb(98, 84, 96), 46, 1.3, 11, 9, 0.15, 0.3)
	local sparks = smoke(unseen(f, v3(110, 1, 40), facing(o, FIRE, 128, 1)), "sparkles_main.dds", rgb(255, 206, 110), rgb(255, 84, 30), 0.8, Quality.n(4), 6, 5, 1, 0.1)
	sparks.Acceleration, sparks.SpreadAngle = v3(-0.8, 0.3, -0.8), Vector2.new(35, 35)
	local heart = part(f, v3(22, 22, 22), cfn(peak + v3(0, TALL - 5, 0)), rgb(255, 172, 74), M.Neon, BALL)
	local burst = smoke(mouth, "fire_main.dds", rgb(255, 210, 120), rgb(200, 40, 20), 28, 0, 1.6, 34, 1, 0.1)
	burst.SpreadAngle = Vector2.new(24, 24)
	local stones: { { p: Part, v: Vector3, late: number } } = {}
	for i = 1, Quality.n(6) do
		local out = face * ang(0, rng:NextNumber(-1.2, 1.2), 0)
		stones[i] = { p = part(f, Vector3.one * rng:NextNumber(3, 5.5), cfn(peak), rgb(255, 150, 60), M.Neon, BALL), v = out.LookVector * rng:NextNumber(16, 36) + v3(0, rng:NextNumber(34, 54), 0), late = i * 0.14 }
	end
	local since, blown, due, flying = -100, false, 0, false
	Life.on("ko", function() due = 0 end) -- it answers a knockout at once
	Life.move(peak + v3(0, 50, 0), 100, function(t, put)
		if t > due and t - since > 8 then since, blown, due = t, false, t + 29 end
		local k = t - since
		heart.Size = Vector3.one * (22 + math.max(0, 1 - math.abs(k - 1) / 2) * 9)
		if k < 0.7 or k > 7 then
			-- Also when nobody saw them come down
			if flying then flying = false; for _, s in stones do put(s.p, cfn(peak)) end end
			return
		end
		flying = true
		if not blown then blown = true; burst:Emit(Quality.n(12)) end
		for _, s in stones do
			local u = k - 0.7 - s.late
			local y = s.v.Y * u - 16 * u * u
			put(s.p, cfn(if u > 0 and y > -TALL * 0.8 then peak + v3(s.v.X * u, TALL + y, s.v.Z * u) else peak))
		end
	end)
end

---------------------------------------------------------------- Water
local function water(f: Instance, o: Vector3, rng: Random)
	-- The cliff bends round the bay: aside, distance, width, height, width of its fall
	for i, c in { { -0.47, 196, 62, 40, 10 }, { -0.25, 208, 56, 54, 13 }, { 0, 216, 66, 66, 24 }, { 0.25, 208, 56, 50, 13 }, { 0.47, 196, 62, 42, 10 } } do
		local cf = facing(o, WATER + c[1], c[2], -4)
		add("block", cf * cfn(0, c[4] / 2, 14), v3(c[3], c[4] + 4, 26), if i % 2 == 0 then M.Slate else M.Limestone)
		add("block", cf * cfn(0, c[4] + 2, 15), v3(c[3] + 3, 5, 30), M.LeafyGrass)
		for k = 0, 5 do add("ball", (cf * cfn((k - 2.5) * c[3] * 0.18 + (if k < 3 then -5 else 5), c[4] + 5 + k * 5 % 3 * 1.5, 4 + k % 2 * 5)).Position, 5.5 + k * 7 % 4, M.LeafyGrass) end
		for s = -1, 1, 2 do
			local x = c[5] / 2 + 6
			add("block", cf * cfn(s * x, c[4] * 0.3, 0), v3(8, c[4] * 0.7, 8), M.Rock)
			add("block", cf * cfn(s * x, c[4] * 0.65, 0), v3(9, 3, 9), M.LeafyGrass)
			add("block", cf * cfn(s * (x + 10), c[4] * 0.16, -1), v3(14, c[4] * 0.45, 12), if i % 2 == 0 then M.Limestone else M.Slate)
			add("block", cf * cfn(s * (x + 10), c[4] * 0.39, -1), v3(15, 3, 13), M.LeafyGrass)
			add("ball", (cf * cfn(s * x, 2, -7)).Position, 5, M.Rock)
		end
		local sheet = part(f, v3(c[5], c[4] + 2, 1), cf * cfn(0, c[4] / 2 + 1, -0.6), rgb(96, 186, 224), M.SmoothPlastic)
		part(f, v3(c[5] + 1, 1.6, 6), cf * cfn(0, c[4] + 3, 1.5), rgb(190, 236, 250), M.SmoothPlastic)
		for s = -1, 1, 2 do
			local foam = band(sheet, v3(s * c[5] * 0.22, c[4] / 2 + 1, -1.2), v3(s * c[5] * 0.22, -c[4] / 2, -2), c[5] * 0.7, WHITE, 0.1)
			flows(foam, 13 + s * 3, 1.1 + s * 0.25)
			foam.LightInfluence = 0.6
		end
		part(f, v3(c[5] + 8, 1.2, 9), cf * cfn(0, 3.4, -5), rgb(226, 246, 252), M.SmoothPlastic, BALL) -- white water at its foot
	end
	for _, s in { -0.12, 0.12 } do smoke(unseen(f, v3(50, 1, 4), facing(o, WATER + s, 204, 0)), "smoke_main.dds", WHITE, rgb(214, 240, 255), 20, 2, 3, 6, 0.2, 0.5) end
	pagoda(f, facing(o, WATER + 0.135, 228, 56), 19, 3, rgb(236, 240, 244), BODY[2], rgb(150, 236, 255))
	pagoda(f, facing(o, WATER - 0.135, 228, 58), 13, 2, rgb(236, 240, 244), BODY[2], rgb(150, 236, 255))
	-- Rocks in the bay, one with a small shrine; houses on stilts; palms on the beach
	for i, s in { -0.4, -0.18, 0.2, 0.42 } do
		local p = o + at(WATER + s, 160 + i % 2 * 16)
		add("cylinder", cfn(p + v3(0, 0, 0)), 14 + i % 3 * 5, 7 - i % 2 * 2, M.Rock)
		add("cylinder", cfn(p + v3(0, 8 + i % 3 * 2.5, 0)), 4, 7.4 - i % 2 * 2, M.LeafyGrass)
	end
	for i, s in { -0.3, 0.31 } do
		local cf = facing(o, WATER + s, 156 + i * 4, 0) * ang(0, s, 0)
		for x = -1, 1, 2 do for z = -1, 1, 2 do part(f, v3(0.8, 9, 0.8), cf * cfn(x * 4.5, 0, z * 4), WOOD, M.Wood) end end
		stand(f, cf, { { v3(13, 0.8, 12), cfn(0, 4, 0), rgb(168, 122, 82), M.WoodPlanks }, { v3(8, 5, 7), cfn(0, 6.8, 1), rgb(238, 230, 210) }, { v3(2.4, 3, 0.4), cfn(0, 6.6, -2.6), LAMP, M.Neon } })
		roof(f, cf * cfn(0, 9.3, 1), 13, 5, BODY[2])
	end
	for i = 0, 4 do Kit.palm(f, o + at(WATER + (i - 2) * 0.24 + 0.05, 127 + i % 2 * 5, 0.4), 15 + i * 5 % 8, i * 1.7, rng) end
	-- The junk sails round the bay
	local wood, sail = rgb(128, 76, 52), rgb(214, 66, 48)
	local junk = bundle(f, {
		{ v3(7, 3.4, 20), cfn(0, 0.6, 0), wood, M.Wood }, { v3(6, 3.6, 7), cfn(0, 3, -11) * ang(0.4, 0, 0), wood, M.Wood }, { v3(7.6, 5, 7), cfn(0, 4, 9) * ang(-0.16, 0, 0), wood, M.Wood }, { v3(7, 0.7, 8), cfn(0, 7, 9), GOLD },
		{ v3(0.8, 24, 0.8), cfn(0, 13, -1), WOOD, M.Wood }, { v3(0.5, 16, 12), cfn(0.8, 15.5, 1) * ang(0.06, 0.35, 0), sail }, { v3(0.5, 9, 7), cfn(0.6, 11, -9) * ang(-0.1, 0.35, 0), sail:Lerp(GOLD, 0.5) }, { v3(1.8, 1.8, 1.8), cfn(0, 9.6, 12), LAMP, M.Neon, BALL },
	})
	Life.move(o + at(WATER, 156), 70, function(t, put)
		local function where(u: number): Vector3 return o + at(WATER + math.sin(u) * 0.4, 158 + math.cos(u) * 13, -1.2) end
		local u = t * 0.055
		junk(put, CFrame.lookAt(where(u), where(u + 0.02)) * cfn(0, math.sin(t * 1.1) * 0.3, 0) * ang(math.sin(t * 0.9) * 0.04, 0, math.sin(t * 0.7) * 0.06))
	end)
	-- A shower crosses the bay and leaves a rainbow
	local grey = rgb(196, 208, 224)
	local cloud = bundle(f, {
		{ v3(48, 18, 26), cfn(0, 8, 0), grey, M.SmoothPlastic, BALL }, { v3(34, 15, 22), cfn(-26, 6, 2), grey:Lerp(BLACK, 0.08), M.SmoothPlastic, BALL }, { v3(36, 16, 22), cfn(27, 6, -1), grey:Lerp(WHITE, 0.2), M.SmoothPlastic, BALL },
		{ v3(30, 18, 18), cfn(7, 15, 3), WHITE, M.SmoothPlastic, BALL }, { v3(18, 9, 14), cfn(-45, 4, 0), grey, M.SmoothPlastic, BALL },
	})
	local host = unseen(f, v3(50, 1, 14), cfn(o))
	local rain = {}
	for i = 1, 3 do
		rain[i] = band(host, v3((i - 2) * 24, 0, i % 2 * 4), v3((i - 2) * 24 + 7, -52, i % 2 * 4), 26, rgb(196, 226, 246), 1)
		flows(rain[i], 60, 1.6 + i * 0.2)
	end
	local drops = smoke(host, "sparkles_main.dds", WHITE, rgb(190, 226, 250), 0.9, Quality.n(12), 1.6, 32, 0.4, 0.1)
	drops.EmissionDirection, drops.Enabled = Enum.NormalId.Bottom, false
	local arch = facing(o, WATER, 186, -2)
	local bow = {}
	for i, c in { rgb(255, 92, 84), rgb(255, 172, 70), rgb(255, 236, 96), rgb(112, 222, 128), rgb(104, 164, 255) } do
		local e = band(unseen(f, Vector3.one, arch), v3(-62 + i * 2.6, 0, 0), v3(62 - i * 2.6, 0, 0), 3, c, 1)
		local a, b = e.Attachment0 :: Attachment, e.Attachment1 :: Attachment
		a.CFrame, b.CFrame = cfn(a.Position) * ang(0, 0, math.pi / 2), cfn(b.Position) * ang(0, 0, math.pi / 2)
		e.CurveSize0, e.CurveSize1, e.Segments, e.LightEmission, e.LightInfluence = 80 - i * 3, i * 3 - 80, 24, 0.3, 0.2
		bow[i] = e
	end
	local wet, bright = 0, 0 -- in twentieths, so the picture changes only when a step is done
	Life.move(o + at(WATER, 180, 30), 110, function(t, put)
		local k = (t + 12) % 84
		local u = k / 40
		if u < 1.05 then
			local cf = facing(o, WATER - 0.42 + u * 0.84, 178, 52 + (1 - smooth(0, 0.16, u) + smooth(0.86, 1.05, u)) * 90)
			cloud(put, cf)
			put(host, cf)
		end
		local w = math.floor(smooth(0.12, 0.24, u) * (1 - smooth(0.78, 0.9, u)) * 20)
		if w ~= wet then
			wet = w
			drops.Enabled = w > 6
			for _, e in rain do e.Transparency = NumberSequence.new(1 - w / 20 * 0.8) end
		end
		local b = math.floor(smooth(28, 35, k) * (1 - smooth(56, 66, k)) * (1 - smooth(17.8, 18.2, Lighting.ClockTime)) * 20) -- none at night
		if b ~= bright then
			bright = b
			for _, e in bow do e.Transparency = NumberSequence.new(1 - b / 20 * 0.62) end
		end
	end)
	-- The bay throws up three fountains at a knockout
	local jet = smoke(unseen(f, v3(70, 1, 6), facing(o, WATER, 146, -1)), "smoke_main.dds", WHITE, rgb(150, 220, 250), 9, 0, 1.6, 34, 0.2, 0.2)
	jet.Acceleration = v3(0, -40, 0)
	Life.on("ko", function() jet:Emit(Quality.n(8)) end)
end

---------------------------------------------------------------- Earth
local eyes: { Part } = {}
local function guardian(f: Instance, cf: CFrame, side: number)
	local a, b, dark = rgb(172, 160, 134), rgb(146, 136, 114), rgb(112, 108, 92)
	local moss, bronze = rgb(110, 152, 76), rgb(176, 138, 78)
	stand(f, cf, {
		{ v3(34, 7, 26), cfn(0, 1, 0), dark, M.Slate }, { v3(28, 3, 21), cfn(0, 5.5, 0), b, M.Slate },
		{ v3(9, 15, 10), cfn(-6, 14, 0), b }, { v3(9, 15, 10), cfn(6, 14, 0), b }, { v3(22, 8, 13), cfn(0, 21, 0), a }, { v3(5, 13, 1.4), cfn(0, 17, -7), bronze },
		{ v3(24, 14, 13), cfn(0, 31, 0), a }, { v3(17, 9, 1.6), cfn(0, 32, -6.8), bronze }, { v3(5, 5, 1), cfn(0, 32, -7.8) * ang(0, 0, math.pi / 4), TINT[3], M.Neon },
		{ v3(10, 7, 14), cfn(-15, 37, 0) * ang(0, 0, 0.2), b }, { v3(10, 7, 14), cfn(15, 37, 0) * ang(0, 0, -0.2), b }, { v3(8, 2, 12), cfn(-15, 41, 0) * ang(0, 0, 0.2), moss, M.Grass },
		{ v3(6, 16, 7), cfn(-14, 28, -3) * ang(-0.35, 0, 0.35), a }, { v3(6, 16, 7), cfn(14, 28, -3) * ang(-0.35, 0, -0.35), a }, { v3(15, 5, 6), cfn(0, 23, -10), b },
		{ v3(11, 10, 10), cfn(0, 43, -0.5), a }, { v3(7, 5, 2), cfn(0, 40, -5.4), b }, { v3(14, 3, 13), cfn(0, 48.5, 0), bronze }, { v3(9, 4, 9), cfn(0, 51.5, 0), b }, { v3(2, 6, 2), cfn(0, 55, 0), GOLD },
		{ v3(4, 26, 2), cfn(0, 11, -12.5), rgb(196, 196, 184) }, { v3(11, 2, 3), cfn(0, 25, -12.5), GOLD }, { v3(12, 1.6, 8), cfn(side * 3, 27, 5) * ang(0, 0, side * 0.2), moss, M.Grass },
	})
	for s = -1, 1, 2 do table.insert(eyes, part(f, v3(2.6, 1.1, 0.6), cf * cfn(s * 2.8, 44.4, -5.6) * ang(0, 0, s * 0.2), TINT[3], M.Neon)) end
end
local function earth(f: Instance, o: Vector3, rng: Random)
	-- The oldest tree
	local root = facing(o, EARTH, 226, 8)
	add("cylinder", root * cfn(0, 0, 0), 12, 42, M.Grass)
	add("cylinder", root * cfn(0, 5, 0), 18, 30, M.Grass)
	local bark = rgb(124, 88, 62)
	local cf = root * cfn(0, 8, 0)
	for k, w in { 24, 19, 17, 15 } do
		cf *= ang(0, 0, (k % 2 - 0.5) * 0.22)
		part(f, v3(15, w, w), cf * cfn(0, 6, 0) * ang(0, 0, math.pi / 2), bark:Lerp(BLACK, k % 2 * 0.1), M.Wood, TUBE)
		cf *= cfn(0, 12, 0)
	end
	for k = 1, 7 do part(f, v3(5, 6, 26), root * ang(0, k / 7 * TAU, 0) * cfn(0, 13, -16) * ang(-0.34, 0, 0), bark, M.Wood) end
	for k = 1, 5 do part(f, v3(5, 28, 5), cf * cfn(0, -6, 0) * ang(0, k / 5 * TAU, 0) * ang(-1, 0, 0) * cfn(0, 13, 0), bark, M.Wood) end
	for k = 1, 17 do
		local a = k * 2.4
		local out = math.sqrt(k / 17) * 33
		local w = rng:NextNumber(25, 33)
		local leaf = if k % 5 == 0 then rgb(236, 190, 78) else rgb(92, 158, 70):Lerp(rgb(150, 194, 84), k % 4 / 4)
		part(f, v3(w, w * 0.62, w), cfn((root * cfn(0, 70 - out * 0.42 + k % 3 * 3, 0)).Position + at(a, out)), leaf, M.Grass, BALL)
	end
	part(f, v3(2.4, 25, 25), root * cfn(0, 25, 0) * ang(0, 0, math.pi / 2 - 0.1), rgb(236, 222, 180), M.Fabric, TUBE) -- the rope of a holy tree
	for k = -2, 2 do part(f, v3(2.6, 5, 0.4), root * cfn(k * 4.4, 21.4 + k * 0.4, -12.6 + math.abs(k) * 1.6), WHITE, M.SmoothPlastic) end
	table.clear(eyes)
	for s = -1, 1, 2 do guardian(f, facing(o, EARTH + s * 0.36, 194, 7), s) end
	Life.on("ko", function()
		for _, p in eyes do p.Color = WHITE end
		task.delay(2, function() for _, p in eyes do p.Color = TINT[3] end end)
	end)
	for i = 1, 8 do
		local a = EARTH + (i - 4.5) * 0.17
		if i == 3 or i == 6 or i == 4 or i == 5 then a = EARTH + (i - 4.5) * 0.09 end
		local r = 188 + i * 5 % 3 * 14
		local q = at(a, r)
		Kit.tree(f, o + at(a, r, height(q.X, q.Z, r)), rng:NextNumber(12, 18), if i % 3 == 0 then rgb(232, 158, 66) else rgb(104, 160, 72), rng)
	end
	-- Stone lanterns and boulders along the rim
	for i = 1, 5 do
		local lamp = facing(o, EARTH + (i - 3) * 0.23, 128, 0)
		stand(f, lamp, { { v3(3, 1.4, 3), cfn(0, 0.8, 0), STONE, M.Limestone }, { v3(1.4, 3, 1.4), cfn(0, 3, 0), STONE, M.Limestone }, { v3(2, 1.6, 2), cfn(0, 5.2, 0), TINT[3], M.Neon }, { v3(4, 0.9, 4), cfn(0, 6.4, 0), STONE:Lerp(BLACK, 0.2), M.Limestone } })
		local w = rng:NextNumber(4, 8)
		part(f, v3(w, w * 0.6, w * 0.8), facing(o, EARTH + (i - 3.4) * 0.23, 135, 0.8) * ang(0.2, i, 0.1), rgb(152, 142, 118), M.Rock)
	end
	-- The turtle: a hill with trees and a shrine on its back, one round in three minutes
	local green, shell = rgb(122, 150, 92), rgb(112, 96, 70)
	local back = bundle(f, {
		{ v3(24, 14, 30), cfn(0, 8, 0), shell, M.Slate, BALL }, { v3(26, 3, 32), cfn(0, 6.4, 0), rgb(168, 146, 98), M.Slate, BALL }, { v3(19, 8, 24), cfn(0, 12, 0), rgb(104, 156, 70), M.Grass, BALL },
		{ v3(1.4, 8, 1.4), cfn(-4, 18, 6), WOOD, M.Wood }, { v3(9, 7, 9), cfn(-4, 23, 6), rgb(238, 160, 74), M.Grass, BALL }, { v3(1.2, 6, 1.2), cfn(4, 17, 8), WOOD, M.Wood }, { v3(7, 5.6, 7), cfn(4, 21, 8), rgb(96, 158, 70), M.Grass, BALL },
		{ v3(5, 4, 5), cfn(0, 17, -4), rgb(230, 218, 190) }, { v3(8, 1.4, 8), cfn(0, 19.4, -4), BODY[3] }, { v3(5, 1.6, 5), cfn(0, 20.8, -4), BODY[3] }, { v3(5.4, 1.6, 1.6), cfn(0, 17, -4), LAMP, M.Neon },
	})
	local head = bundle(f, { { v3(6, 5.4, 9), cfn(0, 0, -5), green }, { v3(6.4, 1.6, 6), cfn(0, 2.6, -5.4), green:Lerp(BLACK, 0.2) }, { v3(6.4, 1, 1.4), cfn(0, 0.9, -7.6), rgb(255, 232, 140), M.Neon } })
	local legs = {}
	for i = 1, 4 do legs[i] = part(f, v3(6, 9, 6.6), cfn(o), green:Lerp(BLACK, 0.12), M.SmoothPlastic) end
	Life.move(o + at(EARTH, 154), 74, function(t, put)
		local function where(u: number): Vector3 return o + at(EARTH + math.sin(u) * 0.42, 154 + math.cos(u) * 8, 0.6) end
		local u, step = t * 0.034, t * 1.5
		local base = CFrame.lookAt(where(u), where(u + 0.03))
		back(put, base * cfn(0, math.abs(math.sin(step)) * 0.5, 0) * ang(0, 0, math.sin(step) * 0.03))
		head(put, base * cfn(0, 7 + math.sin(t * 0.6), -14) * ang(math.sin(t * 0.6) * 0.1 + Life.cheer * 0.35, math.sin(t * 0.27) * 0.4, 0))
		for i, p in legs do
			local s = math.sin(step + (if i == 1 or i == 4 then 0 else math.pi))
			put(p, base * cfn(if i % 2 == 0 then 10 else -10, 3.6 + math.max(0, s) * 1.1, if i < 3 then -9 else 9) * ang(math.cos(step + (if i == 1 or i == 4 then 0 else math.pi)) * 0.25, 0, 0))
		end
	end)
	-- Leaves drift down over the meadow
	local leaves = {}
	for i = 1, Quality.n(10) do leaves[i] = { p = part(f, v3(1.7, 0.2, 1.1), cfn(o), if i % 3 == 0 then rgb(240, 174, 70) else rgb(140, 190, 80), M.SmoothPlastic), at = at(EARTH + rng:NextNumber(-0.5, 0.5), rng:NextNumber(118, 165)), from = rng:NextNumber() } end
	Life.move(o + at(EARTH, 145, 16), 75, function(t, put)
		for i, l in leaves do
			local k = (l.from + t * 0.05) % 1
			put(l.p, cfn(o + l.at + v3(math.sin(t * 0.8 + i) * 5 + k * 14, 36 * (1 - k), math.cos(t * 0.6 + i) * 4)) * ang(math.sin(t * 1.6 + i), t + i, math.cos(t * 1.3 + i) * 0.7))
		end
	end)
end

---------------------------------------------------------------- Air
local function air(f: Instance, o: Vector3, rng: Random)
	local puff = rgb(226, 235, 248)
	for i = 1, 30 do
		local a = AIR + (i / 30 - 0.52) * 1.16
		local r = 150 + i * 7 % 5 * 17
		local w = rng:NextNumber(24, 42)
		part(f, v3(w, w * 0.36, w * 0.8), facing(o, a, r, -6 + (r - 150) * 0.03 + rng:NextNumber(-1, 2)), puff:Lerp(rgb(168, 194, 226), i % 4 * 0.2), M.SmoothPlastic, BALL)
	end
	local function island(a: number, r: number, y: number, w: number)
		local p = o + at(a, r, y)
		for k = 0, 4 do add("cylinder", cfn(p - v3(0, k * w * 0.2 + 2, 0)), w * 0.24, w * (1 - k * 0.2), if k == 0 then M.Grass else M.Slate) end
	end
	-- The white tower
	island(AIR, 212, 30, 34)
	pagoda(f, facing(o, AIR, 212, 32), 21, 4, rgb(242, 245, 250), rgb(84, 156, 196), rgb(255, 226, 150))
	for i = 1, 5 do Kit.tree(f, o + at(AIR + (i - 3) * 0.055, if i == 3 then 236 else 196 + i % 2 * 5, 31), 9, rgb(250, 176, 206), rng) end
	-- Windmills on their own islands, and bridges to the tower
	for i, s in { -0.36, 0.36, 0.17 } do
		local r, y, h = 190 - i // 3 * 26, 14 + i * 2 - i // 3 * 14, 22 - i // 3 * 4
		island(AIR + s, r, y, 15 - i // 3 * 3)
		local cf = facing(o, AIR + s, r, y + 1)
		stand(f, cf, { { v3(8, h * 0.5, 8), cfn(0, h * 0.25, 0), rgb(196, 204, 218) }, { v3(6, h * 0.5, 6), cfn(0, h * 0.75, 0), rgb(214, 220, 232) }, { v3(9, 1, 9), cfn(0, h * 0.5, 0), GOLD }, { v3(8, 5, 8), cfn(0, h + 1.5, 0), rgb(84, 156, 196), M.SmoothPlastic, BALL }, { v3(1.4, 1.4, 5), cfn(0, h, -4), GOLD } })
		local sails = {}
		for k = 1, 4 do sails[k] = part(f, v3(3.6, 13, 0.4), cf, if k % 2 == 0 then rgb(228, 234, 244) else rgb(120, 188, 220), M.SmoothPlastic) end
		Life.move(cf.Position + v3(0, h, 0), 16, function(t, put)
			for k, p in sails do put(p, cf * cfn(0, h, -6.4) * ang(0, 0, t * 0.8 + math.sin(t * 0.2) + k * math.pi / 2) * cfn(0, 8, 0)) end
		end)
		if i < 3 then
			local a, b = o + at(AIR + s * 0.86, 194, y + 1), o + at(AIR + s * 0.4, 204, 31)
			for k = 0, 9 do part(f, v3(5, 0.6, (b - a).Magnitude / 10 + 0.4), CFrame.lookAt(a:Lerp(b, (k + 0.5) / 10) - v3(0, math.sin((k + 0.5) / 10 * math.pi) * 5, 0), b), rgb(180, 132, 92), M.WoodPlanks) end
		end
	end
	-- Carp of cloth stream from tall poles
	for i = 1, 5 do
		local foot = o + at(AIR + (i - 3) * 0.235, 127)
		local tall = 13 + i % 2 * 4
		part(f, v3(0.5, tall, 0.5), cfn(foot + v3(0, tall / 2, 0)), GOLD, M.Metal)
		part(f, v3(1.5, 1.5, 1.5), cfn(foot + v3(0, tall + 0.6, 0)), TINT[4], M.Neon, BALL)
		local color = ({ rgb(96, 176, 220), rgb(240, 120, 96), WHITE, rgb(250, 196, 90), rgb(96, 176, 220) })[i]
		local cloth = {}
		for k = 1, 3 do cloth[k] = part(f, v3(0.4, 3.6 - k * 0.7, 4.2), cfn(foot), color:Lerp(WHITE, (k - 1) * 0.3), M.SmoothPlastic) end
		local along = facing(o, AIR + (i - 3) * 0.235, 127) * ang(0, math.pi / 2, 0)
		Life.move(foot + v3(0, tall, 0), 14, function(t, put)
			local gust = smooth(0.4, 1, math.sin(t * 0.19)) + Life.shake
			local cf = cfn(foot + v3(0, tall - 2, 0)) * along.Rotation * ang(-0.3 + gust * 0.3, 0, 0)
			for k, p in cloth do
				cf *= ang(math.sin(t * 2 - k) * 0.08, math.sin(t * (2.6 + gust) + i - k * 0.9) * 0.3, 0) * cfn(0, 0, -2)
				put(p, cf)
				cf *= cfn(0, 0, -2)
			end
		end)
	end
	-- The sky ship
	local hull, blue = rgb(150, 98, 66), rgb(110, 190, 226)
	local ship = bundle(f, {
		{ v3(7, 4, 18), cfn(0, 0, 0), hull, M.Wood }, { v3(5, 3.4, 8), cfn(0, 1.6, -11) * ang(0.35, 0, 0), hull, M.Wood }, { v3(7.6, 4, 6), cfn(0, 3, 8), rgb(236, 232, 222) }, { v3(9, 1.2, 8), cfn(0, 5.6, 8), blue }, { v3(4, 2.4, 12), cfn(0, -2.8, 0), GOLD },
		{ v3(0.7, 15, 0.7), cfn(0, 7.5, -2), WOOD, M.Wood }, { v3(12, 9, 0.5), cfn(0, 9, -3) * ang(-0.1, 0, 0), rgb(250, 250, 252) }, { v3(9, 2.6, 0.6), cfn(0, 9, -3.4) * ang(-0.1, 0, 0), blue }, { v3(1.6, 1.6, 1.6), cfn(0, 3.6, -15), LAMP, M.Neon, BALL },
	})
	local wings = {}
	for s = 1, 2 do wings[s] = part(f, v3(13, 0.5, 7), cfn(o), rgb(236, 246, 252), M.SmoothPlastic) end
	Life.move(o + at(AIR, 152, 34), 76, function(t, put)
		local function where(u: number): Vector3 return o + at(AIR + math.sin(u) * 0.46, 150 + math.cos(u) * 12, 22 + math.sin(u * 2) * 3) end
		local u = -t * 0.07
		local cf = CFrame.lookAt(where(u), where(u - 0.03)) * ang(math.sin(t * 0.8) * 0.04, 0, 0.08 + math.sin(t * 0.6) * 0.04)
		ship(put, cf)
		for i, p in wings do
			local s = i * 2 - 3
			put(p, cf * cfn(s * 3.4, 0.6, 1) * ang(0, s * -0.25, s * (0.15 + math.sin(t * 1.5) * 0.25)) * cfn(s * 6.4, 0, 0))
		end
	end)
	-- Snow and petals on the wind
	local flakes = smoke(unseen(f, v3(120, 1, 40), facing(o, AIR, 138, 24)), "sparkles_main.dds", WHITE, rgb(255, 206, 226), 0.9, Quality.n(4), 7, 3, 0.1, 0.1)
	flakes.EmissionDirection, flakes.Acceleration = Enum.NormalId.Bottom, v3(1.6, 0, 1.2)
end

---------------------------------------------------------------- The borders
type Fan = { cf: CFrame, body: Part, head: Part, more: Part, monk: boolean, late: number }
local function borders(f: Instance, o: Vector3, rng: Random)
	local cloth = { rgb(232, 88, 64), rgb(72, 156, 216), rgb(140, 192, 92), rgb(244, 246, 250), rgb(246, 194, 92) }
	for i = 0, 3 do
		local a = i * math.pi / 2
		-- The lands on both sides of this border: the one before stands to the right of a viewer in the ring
		local before, after = (i - 1) % 4 + 1, i + 1
		local cf = facing(o, a, 140, 0.4)
		stand(f, cf, { { v3(46, 1.6, 14), cfn(0, 0, 0), STONE, M.Limestone }, { v3(20, 1.4, 6), cfn(0, 0.2, -9), STONE:Lerp(BLACK, 0.1), M.Limestone } })
		for s = -1, 1, 2 do
			local which = if s == 1 then before else after
			local c, lit = BODY[which], TINT[which]
			stand(f, cf, {
				{ v3(8, 4, 8), cfn(s * 15, 2.4, 0), STONE:Lerp(BLACK, 0.12), M.Limestone }, { v3(5, 30, 5), cfn(s * 15, 18, 0) * ang(0, 0, s * 0.03), c }, { v3(0.6, 20, 0.5), cfn(s * 15, 17, -2.7) * ang(0, 0, s * 0.03), lit, M.Neon }, { v3(6, 1.4, 6), cfn(s * 14.8, 26, 0), GOLD },
				{ v3(18, 2.8, 5), cfn(s * 9, 27, 0), c }, { v3(25, 1.6, 9), cfn(s * 11.6, 35, 0) * ang(0, 0, s * 0.05), c:Lerp(BLACK, 0.35) }, { v3(20, 1.6, 6), cfn(s * 9.8, 36.5, 0) * ang(0, 0, s * 0.05), c }, { v3(7, 1.5, 8), cfn(s * 26, 37, 0) * ang(0, 0, s * 0.42), GOLD },
				{ v3(3, 12, 0.4), cfn(s * 8, 20, -2) * ang(0.04, 0, 0), c:Lerp(WHITE, 0.25) }, { v3(3.4, 1, 0.8), cfn(s * 8, 14, -2.3), GOLD },
			})
			-- Two steps of spectators on each side of the gate
			for row = 0, 1 do part(f, v3(26, 3.4 + row * 2.6, 5), facing(o, a - s * 0.27, 132 + row * 5, 0.4 + row * 1.2), (if row == 0 then STONE else STONE:Lerp(BLACK, 0.14)):Lerp(c, 0.2), M.Limestone) end
			part(f, v3(26.4, 1.2, 0.3), facing(o, a - s * 0.27, 129.4, 1.2), c, M.SmoothPlastic)
			local list: { Fan } = {}
			for k = 1, Quality.n(7) do
				local row = k % 2
				local size = rng:NextNumber(0.95, 1.2)
				local p = facing(o, a - s * 0.27 + (k - 4) * 0.026 + rng:NextNumber(-0.006, 0.006), 132 + row * 5, 2.1 + row * 2.5)
				local robe = if rng:NextNumber() < 0.6 then cloth[which] else cloth[rng:NextInteger(1, #cloth)]
				local monk = k % 3 == 0
				list[k] = {
					cf = p * cfn(0, 1.8 * size, 0), monk = monk, late = rng:NextNumber(0, 1),
					body = part(f, v3(2.4, 3.6, 1.6) * size, p, robe, M.SmoothPlastic), head = part(f, v3(1.5, 1.4, 1.4) * size, p, if k % 2 == 0 then rgb(236, 192, 152) else rgb(172, 114, 80), M.SmoothPlastic),
					more = if monk then part(f, v3(0.25, 3.4, 2.6), p, lit:Lerp(c, 0.4), M.SmoothPlastic) elseif k % 3 == 1 then part(f, v3(0.6, 3, 3), p, rgb(230, 198, 128), M.SmoothPlastic, TUBE) else part(f, v3(1.7, 0.7, 1.6) * size, p, rgb(52, 40, 42), M.SmoothPlastic),
				}
			end
			Life.move((cf * cfn(s * 36, 4, 0)).Position, 18, function(t, put)
				for _, p in list do
					local joy = math.clamp(Life.cheer * 1.5 - p.late * 0.3, 0, 1)
					local hop = math.abs(math.sin((t + p.late) * (3 + joy * 3))) * (0.15 + joy * 2.4)
					local c0 = p.cf * cfn(0, hop, 0) * ang(0, math.sin(t * 0.7 + p.late * 9) * 0.25, math.sin(t * 3 + p.late * 6) * (0.05 + joy * 0.12))
					put(p.body, c0)
					local up = c0 * cfn(0, p.body.Size.Y / 2 + 0.6, 0)
					put(p.head, up)
					if p.monk then put(p.more, c0 * cfn(1.6, 3.6 + joy, -0.4) * ang(0, math.pi / 2, 0) * ang(math.sin(t * (3 + joy * 5) + p.late * 7) * (0.2 + joy * 0.5), 0, 0))
					elseif p.more.Shape == TUBE then put(p.more, up * cfn(0, 0.8, 0) * ang(0, 0, math.pi / 2))
					else put(p.more, up * cfn(0, 0.7, 0.1)) end
				end
			end)
		end
		-- The road out of the ring, between lamps, to a rest house
		for k = 0, 2 do
			for s = -1, 1, 2 do
				local r = 158 + k * 17
				local post = facing(o, a, r, 0.6 + smooth(168, 260, r) * 26) * cfn(s * 10, 0, 0)
				stand(f, post, { { v3(1.6, 7, 1.6), cfn(0, 3, 0), STONE, M.Limestone }, { v3(2.6, 2.2, 2.6), cfn(0, 7.4, 0), LAMP, M.Neon }, { v3(4, 0.8, 4), cfn(0, 8.9, 0), BODY[if s == 1 then before else after] } })
			end
		end
		pagoda(f, facing(o, a, 226, 19), 15, 2, rgb(240, 228, 206), rgb(148, 62, 52), LAMP)
		local crest = cf * cfn(0, 31.5, -2)
		part(f, v3(1.6, 9, 9), crest * ang(0, math.pi / 2, 0), GOLD, M.Metal, TUBE)
	end
end

-- The lights of the four lands: a gem in each gate, a line on the rim and pillars of light answer the fight.
local function lights(f: Instance, o: Vector3)
	local gems, edge, pillars, bursts = {}, { {}, {}, {}, {} } :: { { Part } }, {}, {}
	for _, p in f:GetChildren() do
		if p:IsA("Part") and p.Material == M.Neon and p.Size.Z < 0.2 then
			local d = p.Position - o
			table.insert(edge[math.floor(math.atan2(d.Z, d.X) / (math.pi / 2)) % 4 + 1], p)
		end
	end
	for i = 1, 4 do
		local cf = facing(o, (i - 1) * math.pi / 2, 140, 32) * cfn(0, 0, -3.4)
		gems[i] = { p = part(f, v3(4, 4, 4), cf, TINT[i], M.Neon), cf = cf }
		local e = smoke(unseen(f, Vector3.one, facing(o, (i - 0.5) * math.pi / 2, 158, 48)), "sparkles_main.dds", WHITE:Lerp(TINT[i], 0.5), TINT[i], 7, 0, 2.2, 34, 1, 0)
		e.SpreadAngle, e.Drag, e.Acceleration, e.Speed = Vector2.new(180, 180), 2.2, v3(0, -9, 0), NumberRange.new(26, 38)
		bursts[i] = e
	end
	for i = 1, 8 do
		pillars[i] = { p = part(f, v3(1.1, 30, 1.1), cfn(o + at((i - 0.5) * math.pi / 4, 126.5, -20)), if i > 6 then rgb(150, 206, 240) else TINT[(i - 1) // 2 + 1], M.Neon), at = o + at((i - 0.5) * math.pi / 4, 126.5) }
		pillars[i].p.Transparency = 1
	end
	local lit = -100
	Life.move(o, 1000, function(t, put)
		for i, g in gems do put(g.p, g.cf * cfn(0, math.sin(t * 1.4 + i) * 0.5, 0) * ang(math.pi / 4, t * (0.8 + Life.cheer * 3), math.pi / 4)) end
		local k = os.clock() - lit
		if k < 4 then
			for i, p in pillars do
				local u = k - (i - 1) // 2 * 0.25
				put(p.p, cfn(p.at + v3(0, -17 + smooth(0, 0.4, u) * (1 - smooth(1.8, 2.8, u)) * 32, 0)))
			end
		end
	end)
	local function answer()
		if os.clock() - lit < 6 then return end -- twelve fight here: one answer at a time
		lit = os.clock()
		task.spawn(function()
			for _, p in pillars do p.p.Transparency = 0.25 end
			for i = 1, 4 do
				for _, p in edge[i] do p.Color = WHITE end
				bursts[i]:Emit(Quality.n(8))
				task.wait(0.25)
			end
			task.wait(1.2)
			for i = 1, 4 do
				for _, p in edge[i] do p.Color = TINT[i] end
				task.wait(0.25)
			end
			task.wait(1)
			for _, p in pillars do p.p.Transparency = 1 end
		end)
	end
	Life.on("ko", answer)
	Life.on("end", function() answer(); task.delay(6.2, function() if f:IsDescendantOf(workspace) then answer() end end) end)
end

---------------------------------------------------------------- Over all four lands
local function whale(f: Instance, o: Vector3)
	local blue, pale = rgb(62, 104, 164), rgb(226, 232, 234)
	local SHAPE = { { 13, 11, 12 }, { 15, 13, 11 }, { 14, 12, 10 }, { 11, 9, 9 }, { 7.5, 6.5, 9 }, { 4.5, 4, 8 } }
	local body, z = {}, 0
	for i, s in SHAPE do
		z += s[3] / 2
		body[i] = { back = part(f, v3(s[1], s[2] * 0.7, s[3] + 1), cfn(o), blue:Lerp(WHITE, i % 2 * 0.07), M.SmoothPlastic), belly = part(f, v3(s[1] * 0.8, s[2] * 0.4, s[3] + 0.6), cfn(o), pale, M.SmoothPlastic), z = z, h = s[2] }
		z += s[3] / 2
	end
	local head = bundle(f, {
		{ v3(11, 5, 8), cfn(0, 2, -3), blue }, { v3(9.6, 4, 8), cfn(0, -2.4, -2.6), pale }, { v3(13.4, 1.5, 1.6), cfn(0, 0.6, 2), rgb(255, 238, 160), M.Neon },
	})
	-- A little house for a rider on its back, with a lamp before and behind
	local house = bundle(f, { { v3(7, 4, 8), cfn(0, 2, 0), rgb(214, 74, 54) }, { v3(10, 1, 11), cfn(0, 4.4, 0), GOLD }, { v3(6, 2.2, 7), cfn(0, 5.8, 0), rgb(60, 58, 92) }, { v3(7.4, 1.8, 4), cfn(0, 2, 0), LAMP, M.Neon } })
	local fins = {}
	for s = 1, 2 do fins[s] = part(f, v3(14, 1.2, 6), cfn(o), blue:Lerp(BLACK, 0.12), M.SmoothPlastic) end
	for s = 3, 4 do fins[s] = part(f, v3(10, 1, 5.5), cfn(o), blue:Lerp(BLACK, 0.12), M.SmoothPlastic) end
	local R = 154
	local function place(s: number): Vector3
		local a = s / R
		return o + at(a, R + math.sin(a * 4) * 5, 53 + math.sin(a * 4 + 1) * 2.5 + math.sin(s * 0.03) * 2)
	end
	Life.move(o + v3(0, 40, 0), 400, function(t, put)
		local s = t * TAU * R / 62
		local wave = t * 1.3
		local function bone(back: number): CFrame return CFrame.lookAt(place(s - back), place(s - back + 5)) * cfn(0, math.sin(wave - back * 0.07) * back * 0.05, 0) * ang(math.cos(wave - back * 0.07) * -0.06, 0, 0) end
		head(put, bone(-1))
		for i, b in body do
			local cf = bone(b.z)
			put(b.back, cf * cfn(0, b.h * 0.15, 0)); put(b.belly, cf * cfn(0, -b.h * 0.28, 0))
			if i == 2 then
				house(put, cf * cfn(0, b.h * 0.5, 0))
				for k = 1, 2 do local d = k * 2 - 3; put(fins[k], cf * cfn(d * 6.6, -3, 1) * ang(0, d * -0.4, d * (-0.25 + math.sin(wave) * 0.3)) * cfn(d * 7, 0, 0)) end
			end
		end
		local tail = bone(z)
		for k = 3, 4 do local d = k * 2 - 7; put(fins[k], tail * ang(math.sin(wave - 4) * 0.35, d * -0.5, 0) * cfn(d * 4.6, 0, 2)) end
	end)
end
local function birds(f: Instance, o: Vector3)
	local flock = {}
	for i = 1, Quality.n(4) do flock[i] = { part(f, v3(4, 0.3, 1.6), cfn(o), WHITE, M.SmoothPlastic), part(f, v3(4, 0.3, 1.6), cfn(o), WHITE, M.SmoothPlastic) } end
	Life.move(o + v3(0, 20, 0), 300, function(t, put)
		for i, b in flock do
			local a = -t * 0.13 - (i // 2) * 0.045
			local cf = facing(o, a, 134 + (i % 2 * 2 - 1) * (i // 2) * 4, 27 + math.sin(t * 0.5 + i) * 2) * ang(0, math.pi / 2, 0)
			local flap = math.sin(t * 7 + i * 1.3) * 0.5 * smooth(-0.3, 0.3, math.sin(t * 0.9 + i)) + 0.12
			put(b[1], cf * ang(0, 0, -flap) * cfn(-1.9, 0, 0)); put(b[2], cf * ang(0, 0, flap) * cfn(1.9, 0, 0))
		end
	end)
end

-- The day passes while the round runs. A later round begins later in the day.
-- An ultimate has its own sky for some seconds: then clock and brightness are not as we left them, and we wait.
local function day(f: Instance)
	local shown, goal, start, due, since = 1, 1, -1, 0, 0
	local set: { [string]: any } = HOURS[1] :: any
	Life.on("round", function(info) goal, start, due = math.clamp(info.round or 1, 1, 4), -1, 0 end)
	Life.move(Vector3.zero, 1e6, function(t)
		if t < due or not f:IsDescendantOf(workspace) then return end
		if start < 0 then start = t end
		if math.abs(Lighting.ClockTime - set.clock) < 0.004 and math.abs(Lighting.Brightness - set.bright) < 0.004 then since = t elseif t - since < 10 then due = t + 1; return end
		local want = math.min(#HOURS, goal + (t - start) / LONG * (#HOURS - 1))
		local far = want - shown
		due = t + (if math.abs(far) > 0.05 then 0.05 else 2)
		shown += math.clamp(far, -0.04, 0.04)
		local i = math.min(math.floor(shown), #HOURS - 1)
		local a: { [string]: any }, b: { [string]: any } = HOURS[i] :: any, HOURS[i + 1] :: any
		local mix: { [string]: any } = {}
		for name, v in a do mix[name] = if type(v) == "number" then v + (b[name] - v) * (shown - i) else v:Lerp(b[name], shown - i) end
		set = mix
		Scene.hour(mix :: any)
	end)
end

return function(o: Vector3, f: Instance): Vector3?
	Scene.light(HOURS[1])
	Life.begin()
	local rng = Random.new(17)
	Kit.paint(o, f, { from = 120, side = 160, depth = 40, height = height, top = top, water = function(x, z) return land(x, z) == 2 end })
	Kit.rim(f, o, 122.5, STONE, M.Limestone, function(a) return TINT[math.floor(a / (math.pi / 2)) % 4 + 1] end)
	lights(f, o)
	borders(f, o, rng)
	fire(f, o, rng)
	water(f, o, rng)
	earth(f, o, rng)
	air(f, o, rng)
	whale(f, o)
	birds(f, o)
	day(f)
	return o + at(WATER, 196, 10)
end
