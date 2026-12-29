--!strict
-- Emberhold Terrace: the lantern festival below a living volcano. The ring stands in a moat of lava.
--   east   the volcano: a fall of lava, runs down its side, an eruption twice a minute
--   west   the sea at sunset, a five-storey tower of light, boats, lanterns rising from the water
--   north, south   the town on its terraces, with its people, drums and banners
-- Round 1 is at sunset, round 2 at dusk, round 3 under the stars. A lantern dragon circles over it all.
local Kit = require(script.Parent.Kit)
local Life = require(script.Parent.Life)
local People = require(script.Parent.People)
local Quality = require(script.Parent.Parent.Parent.fx.Quality)
local Scene, part, smoke, at, facing, add, smooth, rgb = Kit.Scene, Kit.part, Kit.smoke, Kit.at, Kit.facing, Kit.add, Kit.smooth, Kit.rgb
local M, BALL, TUBE, WHITE, BLACK, GOLD, WOOD, TAU = Kit.M, Kit.BALL, Kit.TUBE, Kit.WHITE, Kit.BLACK, Kit.GOLD, Kit.WOOD, Kit.TAU
local RED, DEEP, LAVA, LAMP = rgb(200, 52, 40), rgb(74, 34, 40), rgb(226, 78, 18), rgb(255, 190, 96)
local ang = CFrame.Angles

-- Sunset, dusk, night. The fighters keep a bright, even light throughout; the land behind them grows darker.
local HOURS: { Scene.Light } = {
	{ clock = 17.5, bright = 2, expose = 0.05, ambient = rgb(134, 108, 108), outdoor = rgb(158, 130, 128), air = rgb(255, 176, 120), decay = rgb(196, 82, 66), haze = 2, density = 0.3, glare = 0.5, tint = rgb(255, 243, 230), sat = 0.1, contrast = 0.1 },
	{ clock = 17.95, bright = 1.8, expose = 0.1, ambient = rgb(136, 112, 128), outdoor = rgb(156, 130, 150), air = rgb(216, 112, 116), decay = rgb(120, 48, 86), haze = 2, density = 0.3, glare = 0.4, tint = rgb(255, 240, 236), sat = 0.1, contrast = 0.1 },
	{ clock = 18.7, bright = 1.8, expose = 0.12, ambient = rgb(128, 116, 142), outdoor = rgb(146, 134, 170), air = rgb(70, 58, 104), decay = rgb(60, 30, 70), haze = 1.4, density = 0.26, glare = 0, tint = rgb(255, 242, 236), sat = 0.12, contrast = 0.12 },
}

---------------------------------------------------------------- Land
local MOUTH = 2.05 -- radians from the volcano at which the moat reaches the sea
local PEAK, TALL, WIDE = 226, 86, 112 -- the volcano: distance, height, radius at its foot
local function height(x: number, z: number, r: number): number
	local a = math.abs(math.atan2(z, x))
	local n = math.noise(x * 0.03, z * 0.03, 4)
	local sea = smooth(MOUTH + 0.05, MOUTH + 0.45, a + n * 0.25 * smooth(90, 130, r))
	if r < 68 then return 0 end -- under the rim, where the floor ends
	if r < 79 then return -3.4 - sea * smooth(66, 76, r) * 12 end
	-- Terraces, each seven studs above the last
	local s = (r + n * 22 - 104) / 20
	local town = if s < 0 then 0.6 else 0.6 + (math.min(math.floor(s), 5) + (if s < 6 then smooth(0, 0.22, s % 1) else 1)) * 6.5
	-- The gorge the lava comes down
	local gorge = 1 - smooth(0.12, 0.34, a)
	town = town * (1 - gorge) + (if r < 112 then -3.4 else 6) * gorge
	return town * (1 - sea) - 13 * sea
end
local function top(x: number, z: number, h: number): Enum.Material
	local r, a = math.sqrt(x * x + z * z), math.abs(math.atan2(z, x))
	if h < -2 then return if a < MOUTH + 0.12 then M.CrackedLava else M.Basalt end
	local n = math.noise(x * 0.04, z * 0.04, 9)
	if a < 0.75 + n * 0.3 or r < 82 then return M.Basalt end
	local step = (h - 0.6) % 6.5
	return if step > 0.5 and step < 6 then M.Basalt elseif n > -0.15 then M.Grass else M.Ground
end

-- Lava running along these points: a glowing bed with brighter streaks moving down it.
local function run(f: Instance, points: { Vector3 }, wide: number, speed: number)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local cf = CFrame.lookAt(a:Lerp(b, 0.5), b)
		local bed = part(f, Vector3.new(wide, wide * 0.3, (b - a).Magnitude + wide * 0.4), cf, LAVA, M.Neon)
		local p, q = Instance.new("Attachment"), Instance.new("Attachment")
		p.Position, q.Position = Vector3.new(0, wide * 0.35, bed.Size.Z / 2), Vector3.new(0, wide * 0.35, -bed.Size.Z / 2)
		p.Parent, q.Parent = bed, bed
		local flow = Instance.new("Beam")
		flow.Attachment0, flow.Attachment1, flow.FaceCamera, flow.Segments = p, q, true, 1
		flow.Texture, flow.TextureMode = "rbxasset://textures/particles/smoke_main.dds", Enum.TextureMode.Wrap
		flow.TextureLength, flow.TextureSpeed, flow.Width0, flow.Width1 = wide * 2, speed, wide * 1.3, wide * 1.3
		flow.Color, flow.LightEmission, flow.LightInfluence = ColorSequence.new(rgb(255, 176, 66)), 0.35, 0
		flow.Transparency, flow.Parent = NumberSequence.new(0.1), bed
	end
end
local function unseen(f: Instance, size: Vector3, cf: CFrame): Part
	local p = part(f, size, cf, BLACK, M.SmoothPlastic)
	p.Transparency = 1
	return p
end

local function volcano(f: Instance, o: Vector3)
	local peak = o + at(0, PEAK)
	local function radius(y: number): number return 13 + WIDE * (1 - math.clamp(y / TALL, 0, 1)) ^ 1.45 end
	for y = 0, TALL - 6, 7 do add("cylinder", CFrame.new(peak + Vector3.new(0, y + 1, 0)), 9, radius(y + 2), M.Basalt) end
	add("cylinder", CFrame.new(peak + Vector3.new(0, TALL - 1, 0)), 5, 10, M.CrackedLava)
	local face = CFrame.lookAt(peak, o)
	-- Three runs down the side towards the ring
	for i, s in { -0.62, 0.04, 0.66 } do
		local points = {}
		for k = 0, 9 do
			local y = (TALL - 1) * (1 - k / 9) ^ 1.25 + 4
			table.insert(points, (face * ang(0, s + math.sin(k * 1.1 + i) * 0.1, 0) * CFrame.new(0, y, -radius(y) - 0.4)).Position)
		end
		run(f, points, if i == 2 then 5.5 else 3.6, 0.45)
	end
	-- The great fall into the moat, and two thin ones
	local cliff = facing(o, 0, 113)
	for _, b in { { 0, 8, 9, 34, 27 }, { -24, 6, 12, 22, 21 }, { 25, 5, 12, 24, 18 }, { -42, 3, 15, 22, 15 }, { 44, 2, 15, 22, 13 }, { -12, 12, 20, 26, 34 }, { 16, 11, 21, 24, 30 } } do
		add("block", cliff * CFrame.new(b[1], b[2] - 2, b[3]) * ang(0, b[1] * -0.012, 0), Vector3.new(b[4], b[5], 18), M.Basalt)
		add("ball", (cliff * CFrame.new(b[1] + 7, b[2] + b[5] / 2 - 5, b[3] + 1)).Position, 8, M.Basalt)
	end
	for _, c in { { 0, 21, 13 }, { -23, 16.5, 4.5 }, { 26, 13.5, 3.6 } } do
		local x, h, wide = c[1], c[2], c[3]
		run(f, { (cliff * CFrame.new(x, h, 8)).Position, (cliff * CFrame.new(x, h - 0.5, -1.4)).Position, (cliff * CFrame.new(x, h * 0.5, -2.6)).Position, (cliff * CFrame.new(x, -4, -3)).Position }, wide, 0.7)
		local foot = unseen(f, Vector3.new(wide, 1, 2), cliff * CFrame.new(x, -1, -5))
		smoke(foot, "smoke_main.dds", rgb(255, 150, 80), rgb(110, 66, 62), wide * 0.7 + 4, 2.5, 2.6, 7, 0.2, 0.55)
		local spray = smoke(foot, "sparkles_main.dds", rgb(255, 220, 130), rgb(255, 90, 30), 0.9, wide, 1.4, 15, 1, 0)
		spray.SpreadAngle, spray.Acceleration = Vector2.new(35, 35), Vector3.new(0, -18, 0)
	end
	-- Smoke over the crater, lit from below
	local mouth = unseen(f, Vector3.one, CFrame.new(peak + Vector3.new(0, TALL + 4, 0)))
	smoke(mouth, "smoke_main.dds", rgb(255, 140, 80), rgb(92, 78, 92), 44, 1.8, 13, 8, 0.15, 0.3)
	local heart = part(f, Vector3.new(20, 20, 20), CFrame.new(peak + Vector3.new(0, TALL - 6, 0)), rgb(255, 168, 70), M.Neon, BALL)
	-- Twice a minute it throws glowing rock. The stones wait inside the mountain in between.
	local burst = smoke(mouth, "core_main.dds", rgb(255, 210, 120), rgb(200, 40, 20), 26, 0, 1.6, 34, 1, 0.1)
	burst.Texture, burst.SpreadAngle = "rbxasset://textures/particles/fire_main.dds", Vector2.new(24, 24)
	local stones: { { p: Part, v: Vector3, late: number } } = {}
	local rng = Random.new(41)
	for i = 1, Quality.n(14) do
		local out = CFrame.lookAt(Vector3.zero, o - peak) * ang(0, rng:NextNumber(-1.3, 1.3), 0)
		local size = rng:NextNumber(2, 4.5)
		stones[i] = { p = part(f, Vector3.one * size, CFrame.new(peak), rgb(255, 150, 60), M.Neon, BALL), v = out.LookVector * rng:NextNumber(14, 34) + Vector3.new(0, rng:NextNumber(38, 60), 0), late = i * 0.12 }
	end
	local EVERY, blown, flying = 27, -1, false
	Life.move(peak + Vector3.new(0, 60, 0), 90, function(t, put)
		local n, k = t // EVERY, t % EVERY
		local swell = math.max(0, 1 - math.abs(k - 1.4) / 2.6) -- the mouth glows brighter before it throws
		heart.Size = Vector3.one * (20 + swell * 9 + math.sin(t * 1.7) * 0.8)
		if k > 1.2 and k < 6.5 then
			flying = true
			if blown ~= n then blown = n; burst:Emit(Quality.n(26)) end
			for _, s in stones do
				local u = k - 1.2 - s.late
				local y = s.v.Y * u - 17 * u * u
				put(s.p, CFrame.new(if u > 0 and y > -TALL * 0.8 then peak + Vector3.new(s.v.X * u, TALL + y, s.v.Z * u) else peak))
			end
		elseif flying then -- also when nobody saw them come down
			flying = false
			for _, s in stones do put(s.p, CFrame.new(peak)) end
		end
	end)
end

-- Plates of dark crust drift round the moat from the fall to the sea, where they go under in steam.
local function moat(f: Instance, o: Vector3)
	local rng = Random.new(7)
	local n = Quality.n(34)
	for side = -1, 1, 2 do
		local list = {}
		for i = 1, n // 2 do
			local w = rng:NextNumber(2.6, 6)
			list[i] = { p = part(f, Vector3.new(0.7, w, w * rng:NextNumber(0.6, 1)), CFrame.new(o), rgb(58, 44, 46), M.Basalt, TUBE), r = rng:NextNumber(71, 76.5), from = i / (n // 2), turn = rng:NextNumber(0, 3), pace = rng:NextNumber(0.9, 1.1) }
		end
		Life.move(o + at(side * 0.9, 60), 56, function(t, put)
			for _, c in list do
				local k = (c.from + t * 0.011 * c.pace) % 1
				local low = smooth(0.94, 1, k) + 1 - smooth(0, 0.05, k)
				put(c.p, CFrame.new(o + at(side * (0.05 + k * (MOUTH + 0.05)), c.r, -1.5 - low * 1.4 + math.sin(t * 1.3 + c.turn * 4) * 0.12)) * ang(0, c.turn + t * 0.05, math.pi / 2))
			end
		end)
		local steam = unseen(f, Vector3.new(16, 1, 12), CFrame.new(o + at(side * (MOUTH + 0.2), 74, -1)))
		smoke(steam, "smoke_main.dds", rgb(236, 224, 226), rgb(200, 186, 196), 16, 2.6, 4.5, 6, 0, 0.62)
	end
	-- Sparks rise all over the ring, few and small.
	local field = unseen(f, Vector3.new(128, 1, 128), CFrame.new(o + Vector3.new(0, 1, 0)))
	local e = smoke(field, "sparkles_main.dds", rgb(255, 200, 110), rgb(255, 80, 30), 0.45, Quality.n(16), 7, 4.5, 1, 0.1)
	e.Acceleration, e.SpreadAngle = Vector3.new(0.5, 0.3, 0.3), Vector2.new(40, 40)
end

---------------------------------------------------------------- Buildings
-- A roof with deep eaves whose corners turn up. cf is the middle of its lower edge.
local function roof(f: Instance, cf: CFrame, w: number, d: number, h: number, color: Color3)
	part(f, Vector3.new(w, 0.7, d), cf * CFrame.new(0, 0.3, 0), color:Lerp(BLACK, 0.3), M.SmoothPlastic)
	part(f, Vector3.new(w * 0.8, h * 0.5, d * 0.78), cf * CFrame.new(0, h * 0.3 + 0.4, 0), color, M.SmoothPlastic)
	part(f, Vector3.new(w * 0.56, h * 0.5, d * 0.5), cf * CFrame.new(0, h * 0.7 + 0.4, 0), color:Lerp(WHITE, 0.06), M.SmoothPlastic)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do part(f, Vector3.new(w * 0.2, 0.6, w * 0.2), cf * CFrame.new(sx * w * 0.49, 0.9, sz * d * 0.49) * ang(sz * -0.35, 0, sx * 0.35), GOLD, M.SmoothPlastic) end
	end
end
local windows: { { p: Part, from: number } } = {} -- lit from this round on
local function house(f: Instance, cf: CFrame, w: number, h: number, d: number, rng: Random)
	local wall = rgb(226, 200, 164):Lerp(rgb(168, 116, 92), rng:NextNumber())
	local tiles = RED:Lerp(DEEP, rng:NextNumber(0.1, 0.9))
	local floors = if rng:NextNumber() < 0.45 then 2 else 1
	part(f, Vector3.new(w + 1.4, 3, d + 1.4), cf * CFrame.new(0, -0.6, 0), rgb(84, 74, 78), M.Slate)
	for k = 0, floors - 1 do
		local s = 1 - k * 0.28
		local y = 0.9 + k * (h + 2.6)
		part(f, Vector3.new(w * s, h, d * s), cf * CFrame.new(0, y + h / 2, 0), wall, M.SmoothPlastic)
		for x = -1, 1, 2 do part(f, Vector3.new(0.8, h, 0.8), cf * CFrame.new(x * w * s / 2, y + h / 2, -d * s / 2), WOOD, M.Wood) end
		roof(f, cf * CFrame.new(0, y + h, 0), w * s + 5, d * s + 5, 4.4, tiles)
		local n = if k == 0 then 3 else 2
		for x = 1, n do
			local p = part(f, Vector3.new(w * s / n * 0.55, h * 0.5, 0.3), cf * CFrame.new((x - (n + 1) / 2) * w * s / n, y + h * 0.5, -d * s / 2 - 0.12), rgb(96, 66, 60), M.Neon)
			table.insert(windows, { p = p, from = rng:NextInteger(1, 3) })
		end
	end
end
-- The tower in the sea: five storeys, every window alight.
local function tower(f: Instance, cf: CFrame)
	part(f, Vector3.new(30, 6, 30), cf * CFrame.new(0, -1, 0), rgb(110, 100, 104), M.Slate)
	part(f, Vector3.new(24, 2, 24), cf * CFrame.new(0, 2.6, 0), rgb(196, 182, 164), M.Limestone)
	local y = 3.6
	for k = 0, 4 do
		local w = 17 - k * 2.3
		part(f, Vector3.new(w, 6, w), cf * CFrame.new(0, y + 3, 0), rgb(178, 48, 40), M.SmoothPlastic)
		for x = -1, 1 do
			part(f, Vector3.new(w * 0.2, 3.6, 0.3), cf * CFrame.new(x * w * 0.3, y + 3, -w / 2 - 0.1), LAMP, M.Neon)
			part(f, Vector3.new(0.3, 3.6, w * 0.2), cf * CFrame.new(w / 2 + 0.1, y + 3, x * w * 0.3), LAMP, M.Neon)
		end
		roof(f, cf * CFrame.new(0, y + 6, 0), w + 8, w + 8, 3.6, rgb(58, 56, 82))
		y += 9
	end
	part(f, Vector3.new(0.9, 9, 0.9), cf * CFrame.new(0, y + 3, 0), GOLD, M.Metal)
	part(f, Vector3.new(2.6, 2.6, 2.6), cf * CFrame.new(0, y + 5, 0), LAMP, M.Neon, BALL)
end

-- The temple of the town: a long stair with a lamp on every landing, and a great hall at its head.
local function hall(f: Instance, foot: CFrame)
	for k = 0, 11 do part(f, Vector3.new(20, 3.4, 4.4), foot * CFrame.new(0, k * 1.9 + 4, 4 + k * 4), rgb(170, 154, 142):Lerp(rgb(126, 110, 108), k % 2), M.Slate) end
	for k = 0, 3 do
		for s = -1, 1, 2 do
			local at = foot * CFrame.new(s * 11.6, k * 5.7 + 5, 6 + k * 12)
			part(f, Vector3.new(1.6, 9, 1.6), at, rgb(96, 84, 88), M.Slate)
			part(f, Vector3.new(2.4, 2.4, 2.4), at * CFrame.new(0, 5.4, 0), LAMP, M.Neon)
			part(f, Vector3.new(3.6, 0.8, 3.6), at * CFrame.new(0, 7, 0), rgb(70, 60, 66), M.Slate)
		end
	end
	local floor = foot * CFrame.new(0, 26, 62)
	part(f, Vector3.new(58, 26, 30), floor * CFrame.new(0, -12.6, 0), rgb(108, 94, 96), M.Slate)
	part(f, Vector3.new(40, 11, 16), floor * CFrame.new(0, 5.5, 3), rgb(255, 170, 84), M.Neon)
	for x = -3, 3 do part(f, Vector3.new(2, 11.4, 2), floor * CFrame.new(x * 6.9, 5.6, -6.6), RED, M.SmoothPlastic) end
	for x = -2, 2 do part(f, Vector3.new(4.6, 7, 0.5), floor * CFrame.new(x * 6.9 + 3.4, 3.8, -5.4), rgb(110, 40, 34), M.SmoothPlastic) end
	roof(f, floor * CFrame.new(0, 11, 0), 54, 26, 8, DEEP)
	part(f, Vector3.new(26, 5, 11), floor * CFrame.new(0, 20.5, 1), rgb(178, 48, 40), M.SmoothPlastic)
	roof(f, floor * CFrame.new(0, 23, 1), 36, 18, 7, DEEP)
end

---------------------------------------------------------------- What hangs and flies
-- Lanterns on a line between two poles, swinging in the wind and harder after a heavy blow.
local function line(f: Instance, a: Vector3, b: Vector3, n: number, phase: number)
	local across = (b - a).Unit:Cross(Vector3.yAxis)
	local list = {}
	for k = 1, n do
		local red = k % 2 == 0
		list[k] = { p = part(f, Vector3.new(1.7, 2.1, 1.7), CFrame.new(a), if red then rgb(255, 92, 58) else rgb(255, 184, 84), M.Neon, BALL), at = a:Lerp(b, k / (n + 1)) - Vector3.new(0, math.sin(k / (n + 1) * math.pi) * 3, 0) }
	end
	Life.move(a:Lerp(b, 0.5), (b - a).Magnitude / 2, function(t, put)
		for k, l in list do
			local s = math.sin(t * 1.5 + phase + k * 0.5) * (0.35 + Life.shake * 1.5)
			put(l.p, CFrame.new(l.at + across * s + Vector3.new(0, math.abs(s) * 0.3 - 1, 0)))
		end
	end)
end
-- A tall banner on a pole; its cloth runs in waves from the pole outwards.
local function banner(f: Instance, foot: CFrame, color: Color3, phase: number)
	part(f, Vector3.new(0.45, 17, 0.45), foot * CFrame.new(0, 8.5, 0), WOOD, M.Wood)
	part(f, Vector3.new(4.4, 0.35, 0.35), foot * CFrame.new(1.8, 16.4, 0), GOLD, M.Metal)
	local cloth = {}
	for k = 1, 3 do cloth[k] = part(f, Vector3.new(1.35, 11, 0.16), foot, if k == 2 then color:Lerp(WHITE, 0.75) else color, M.SmoothPlastic) end
	Life.move((foot * CFrame.new(1.5, 10, 0)).Position, 9, function(t, put)
		local cf = foot * CFrame.new(0.2, 10.7, 0)
		for k, p in cloth do
			local turn = math.sin(t * 3.1 + phase - k * 0.9) * (0.2 + Life.shake * 0.25)
			cf *= ang(0, turn, 0) * CFrame.new(0.66, 0, 0)
			put(p, cf)
			cf *= CFrame.new(0.66, 0, 0)
		end
	end)
end
-- Paper lanterns rise from the sea all evening; more of them after dark.
local function risers(f: Instance, o: Vector3)
	local rng = Random.new(23)
	for g = 1, 6 do
		local mid = o + at(math.pi + (g - 3.5) * 0.36, 150)
		local list = {}
		for i = 1, Quality.n(9) do
			local s = rng:NextNumber(1.6, 3)
			local p = part(f, Vector3.new(s, s * 1.35, s), CFrame.new(mid), LAMP:Lerp(rgb(255, 120, 60), rng:NextNumber()), M.Neon)
			list[i] = { p = p, at = mid + at(rng:NextNumber(0, TAU), rng:NextNumber(4, 62)), from = rng:NextNumber(), pace = rng:NextNumber(0.8, 1.2), turn = rng:NextNumber(0, 6) }
		end
		Life.move(mid + Vector3.new(0, 45, 0), 85, function(t, put)
			for _, l in list do
				local k = (l.from + t * 0.013 * l.pace) % 1
				put(l.p, CFrame.new(l.at + Vector3.new(math.sin(t * 0.3 + l.turn) * 3, -4 + k * 120, math.cos(t * 0.23 + l.turn) * 3)) * ang(math.sin(t * 0.8 + l.turn) * 0.08, l.turn + t * 0.1, 0))
			end
		end)
	end
end
local function boats(f: Instance, o: Vector3)
	for i = 1, 5 do
		local r, side = 98 + i * 13, if i % 2 == 0 then 1 else -1
		local wood = rgb(116, 72, 54)
		local hull, bow, stern = part(f, Vector3.new(3.6, 1.8, 9), CFrame.new(o), wood, M.Wood), part(f, Vector3.new(2.6, 1.4, 4), CFrame.new(o), wood, M.Wood), part(f, Vector3.new(2.6, 1.4, 4), CFrame.new(o), wood, M.Wood)
		local cabin, lamp = part(f, Vector3.new(3, 2.6, 3.4), CFrame.new(o), RED, M.SmoothPlastic), part(f, Vector3.new(1.6, 2, 1.6), CFrame.new(o), LAMP, M.Neon, BALL)
		Life.move(o + at(math.pi, r), r * 0.7, function(t, put)
			local a = math.pi + math.sin(t * 0.045 * side + i * 1.9) * 0.62
			local way = if math.cos(t * 0.045 * side + i * 1.9) * side > 0 then 1 else -1
			local cf = CFrame.new(o + at(a, r, -1.1 + math.sin(t * 1.1 + i) * 0.25)) * ang(0, -a + (if way > 0 then math.pi else 0), 0) * ang(math.sin(t * 0.9 + i) * 0.05, 0, math.sin(t * 1.2 + i * 2) * 0.06)
			put(hull, cf); put(bow, cf * CFrame.new(0, 0.7, -5.4) * ang(0.42, 0, 0)); put(stern, cf * CFrame.new(0, 0.7, 5.4) * ang(-0.42, 0, 0))
			put(cabin, cf * CFrame.new(0, 2, 0.6)); put(lamp, cf * CFrame.new(0, 4.3, -3))
		end)
	end
end
-- The lantern dragon: a head and a long body of lit ribs, winding round the whole arena.
local function dragon(f: Instance, o: Vector3)
	local LONG = 26
	local ribs = {}
	for i = 1, LONG do
		local s = 4.6 * math.min(1, 0.55 + i * 0.12) * (1 - smooth(LONG * 0.5, LONG + 4, i) * 0.8)
		ribs[i] = {
			body = part(f, Vector3.new(s, s, 3.4), CFrame.new(o), if i % 2 == 0 then rgb(255, 96, 44) else rgb(255, 176, 70), M.Neon),
			back = part(f, Vector3.new(0.5, s * 0.5, 3), CFrame.new(o), GOLD, M.SmoothPlastic), s = s,
		}
	end
	local function lump(x: number, y: number, z: number, c: Color3, m: Enum.Material?): Part return part(f, Vector3.new(x, y, z), CFrame.new(o), c, m or M.SmoothPlastic) end
	local head: { { p: Part, cf: CFrame } } = {
		{ p = lump(6, 4.4, 6, RED), cf = CFrame.new(0, 0.6, 0) }, { p = lump(4.6, 2, 5, RED), cf = CFrame.new(0, 0.2, -5) },
	}
	local jaw = lump(4.2, 1, 5, GOLD)
	for s = -1, 1, 2 do
		table.insert(head, { p = lump(1.3, 1.5, 0.6, rgb(255, 240, 170), M.Neon), cf = CFrame.new(s * 1.9, 1.6, -3.1) })
		table.insert(head, { p = lump(0.8, 0.8, 6, GOLD), cf = CFrame.new(s * 2, 4, 2.6) * ang(0.5, s * -0.25, 0) })
		table.insert(head, { p = lump(0.35, 0.35, 7, GOLD), cf = CFrame.new(s * 3.4, 0.4, -5) * ang(0, s * 0.55, 0) * CFrame.new(0, 0, 2) })
		table.insert(head, { p = lump(1, 3, 4, rgb(255, 176, 70), M.Neon), cf = CFrame.new(s * 3.6, 0.8, 1.6) * ang(0, s * 0.5, s * -0.3) })
	end
	-- Where it is after s studs: a wide circle that swells and dips.
	local R = 116
	local function place(s: number): Vector3
		local a = s / R
		return o + at(a, R + math.sin(a * 5) * 9, 31 + math.sin(a * 3 + 1) * 7 + math.sin(s * 0.075) * 2.6)
	end
	Life.move(o + Vector3.new(0, 24, 0), 400, function(t, put)
		local s = t * 13
		local eye = workspace.CurrentCamera.CFrame
		local cf = CFrame.lookAt(place(s), place(s + 4))
		for _, h in head do put(h.p, cf * h.cf) end
		put(jaw, cf * CFrame.new(0, -1.4, -2) * ang(-0.16 - math.abs(math.sin(t * 0.9)) * 0.22 - Life.cheer * 0.35, 0, 0) * CFrame.new(0, 0, -2.4))
		for i, r in ribs do
			local b = s - 2.4 - i * 3.2
			local p = place(b)
			if not Life.all and (p - eye.Position):Dot(eye.LookVector) < -6 then continue end
			local c = CFrame.lookAt(p, place(b + 3))
			put(r.body, c); put(r.back, c * CFrame.new(0, r.s * 0.72, 0))
		end
	end)
end
-- Fireworks over the town: at a knockout, at the end, and now and then once it is dark.
local function fireworks(f: Instance, o: Vector3)
	local rng = Random.new(77)
	local shells = {}
	for i, c in { rgb(255, 196, 90), rgb(255, 92, 70), rgb(150, 220, 255), rgb(255, 150, 210) } do
		local host = unseen(f, Vector3.one, CFrame.new(o))
		local e = smoke(host, "sparkles_main.dds", WHITE:Lerp(c, 0.4), c, 3.2, 0, 1.9, 34, 1, 0)
		e.SpreadAngle, e.Drag, e.Acceleration, e.Speed = Vector2.new(180, 180), 2.2, Vector3.new(0, -9, 0), NumberRange.new(26, 38)
		local flash = smoke(host, "core_main.dds", c, c, 26, 0, 0.35, 0, 1, 0.2)
		flash.Texture = "rbxasset://textures/particles/fire_sparks_main.dds"
		local spark = part(f, Vector3.new(1, 5, 1), CFrame.new(o), rgb(255, 220, 150), M.Neon)
		spark.Transparency = 1
		shells[i] = { host = host, e = e, flash = flash, spark = spark }
	end
	local nextOne = 0
	local function fire(count: number)
		task.spawn(function()
			for _ = 1, count do
				nextOne = nextOne % #shells + 1
				local s = shells[nextOne]
				-- Where the player is looking, a little to one side
				local look = workspace.CurrentCamera.CFrame.LookVector
				local a = math.atan2(look.Z, look.X) + rng:NextNumber(-0.55, 0.55)
				local high = o + at(a, rng:NextNumber(150, 185), rng:NextNumber(48, 66))
				task.spawn(function()
					s.spark.Transparency = 0
					for k = 1, 16 do
						if not s.spark.Parent then return end
						s.spark.CFrame = CFrame.new(high - Vector3.new(0, 44 * (1 - k / 16) ^ 2, 0))
						task.wait(1 / 24)
					end
					s.spark.Transparency = 1
					s.host.CFrame = CFrame.new(high)
					s.e:Emit(Quality.n(64))
					s.flash:Emit(1)
				end)
				task.wait(rng:NextNumber(0.25, 0.6))
				if not f:IsDescendantOf(workspace) then return end
			end
		end)
	end
	Life.on("ko", function() fire(4) end)
	Life.on("end", function() fire(12) end)
	local dark, due = false, 0
	Life.on("round", function(info) dark = (info.round or 1) >= 2 end)
	Life.move(o, 1000, function(t)
		if t > due then
			if dark and due > 0 then fire(2) end
			due = t + rng:NextNumber(11, 19)
		end
	end)
end

---------------------------------------------------------------- All of it
return function(o: Vector3, f: Instance): Vector3?
	Scene.light(HOURS[1])
	Life.begin()
	Life.hours(HOURS)
	table.clear(windows)
	local rng = Random.new(3)
	Kit.paint(o, f, { from = 60, side = 112, depth = 18, height = height, top = top, water = function(x, z) return math.abs(math.atan2(z, x)) > MOUTH + 0.1 end })
	Kit.rim(f, o, 62.5, rgb(92, 72, 74), M.Basalt, function() return rgb(255, 120, 50) end)
	volcano(f, o)
	moat(f, o)
	tower(f, facing(o, math.pi + 0.42, 136, 0))
	-- The far bank of the moat glows, all the way from the fall to the sea.
	for side = -1, 1, 2 do
		for k = 1, 24 do
			local a = side * (0.22 + k / 24 * (MOUTH - 0.3))
			part(f, Vector3.new(6.9, 1.5 + k % 3 * 0.5, 1.6), facing(o, a, 80, 0.2) * ang(0, 0, (k % 2 - 0.5) * 0.06), LAVA:Lerp(rgb(255, 140, 50), k % 4 / 4), M.Neon)
			part(f, Vector3.new(7.4, 1.4, 2.6), facing(o, a, 81, 1.5 + k % 3 * 0.25) * ang(0, 0, (k % 2 - 0.5) * 0.1), rgb(58, 46, 50), M.Basalt)
		end
	end
	hall(f, facing(o, math.pi / 2, 103, 0))
	for side = -1, 1, 2 do
		local mid = side * math.pi / 2
		-- The stand: three steps with people, a drum in the middle of the front one
		for row = 0, 2 do
			local r, y = 85 + row * 5.6, 1.8 + row * 2.6
			for k = -5, 5 do
				local a = mid + k * 0.098
				part(f, Vector3.new(r * 0.1, 5.4, 5.8), facing(o, a, r, y - 2.7), rgb(122, 92, 84):Lerp(rgb(92, 72, 74), (k + row) % 2 * 0.5), M.Slate)
				if row == 0 and k ~= 0 then part(f, Vector3.new(r * 0.095, 1.5, 0.12), facing(o, a, r - 3, y - 0.9), if k % 2 == 0 then RED else GOLD, M.SmoothPlastic) end
			end
		end
		local list = {}
		for row = 0, 2 do
			for k = 1, 13 do
				local a = mid + (k - 7 + row % 2 * 0.5) * 0.083 + rng:NextNumber(-0.012, 0.012)
				if row == 0 and math.abs(a - mid) < 0.15 then continue end
				table.insert(list, facing(o, a, 85 + row * 5.6 + rng:NextNumber(-0.6, 0.6), 1.8 + row * 2.6))
			end
		end
		People.crowd(f, list, rng)
		People.drum(f, facing(o, mid, 85, 1.8), 8)
		for k = -3, 3 do
			if k ~= 0 then banner(f, facing(o, mid + k * 0.19, 80, 0), if k % 2 == 0 then RED else rgb(236, 150, 50), k) end
		end
		-- Lines of lanterns over the stand
		for k = -2, 1 do
			local a, b = o + at(mid + k * 0.3, 103, 20), o + at(mid + (k + 1) * 0.3, 103, 20)
			part(f, Vector3.new(0.8, 22, 0.8), CFrame.new(a - Vector3.new(0, 10, 0)), WOOD, M.Wood)
			line(f, a, b, 6, k)
		end
		part(f, Vector3.new(0.8, 22, 0.8), CFrame.new(o + at(mid + 0.6, 103, 10)), WOOD, M.Wood)
		-- The town, rising behind it
		for i = 1, 13 do
			if side == 1 and math.abs(i - 7) < 2 then continue end -- the stairs to the temple
			local a = mid + side * (i - 7) * 0.125 + rng:NextNumber(-0.03, 0.03)
			local r = 117 + (i * 5 % 3) * 21 + rng:NextNumber(-2, 2)
			local p = at(a, r)
			house(f, facing(o, a, r, height(p.X, p.Z, r)), rng:NextNumber(11, 15), rng:NextNumber(5.5, 7), rng:NextNumber(9, 12), rng)
		end
		-- A gate of the town beside the stand, on either side
		for s = -1, 1, 2 do Kit.gate(f, facing(o, mid + s * 0.78, 92, 0), 0.8, RED, LAMP) end
	end
	for i = 0, 7 do
		local p = o + at(i * TAU / 8 + TAU / 16, 66.5)
		part(f, Vector3.new(1.8, 8, 1.8), CFrame.new(p + Vector3.new(0, -0.6, 0)), rgb(70, 56, 58), M.Basalt)
		part(f, Vector3.new(1, 4.4, 4.4), CFrame.new(p + Vector3.new(0, 3.6, 0)) * ang(0, 0, math.pi / 2), GOLD, M.Metal, TUBE)
		Kit.flame(f, p + Vector3.new(0, 4.2, 0), 6)
	end
	Life.on("round", function(info)
		for _, w in windows do w.p.Color = if (info.round or 1) >= w.from then LAMP:Lerp(rgb(255, 140, 70), (w.from - 1) * 0.3) else rgb(96, 66, 60) end
	end)
	risers(f, o)
	boats(f, o)
	dragon(f, o)
	fireworks(f, o)
	return nil
end
