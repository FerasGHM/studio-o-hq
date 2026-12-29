--!strict
-- Plaza Ring: the market plaza of the old capital, where the four lands meet, on the day of the tournament.
--   west   the palace: a great clock, two bell towers that ring, the stand of the guests
--   south  the canal: a high arched bridge, barges passing under it, a water wheel at the mill
--   north  the market: streets climbing a hill below the oldest ginkgo tree of the land
--   east   the valley: rice terraces, needle mountains in the mist, paper balloons, a procession
-- Round 1 is a fresh morning, round 2 a warm afternoon with sun showers and a rainbow, round 3 a blue evening
-- with lanterns and fireworks. The clock strikes every forty seconds and after every knockout.
local Kit = require(script.Parent.Kit)
local Life = require(script.Parent.Life)
local People = require(script.Parent.People)
local Quality = require(script.Parent.Parent.Parent.fx.Quality)
local Scene, part, smoke, at, facing, add, smooth, rgb = Kit.Scene, Kit.part, Kit.smoke, Kit.at, Kit.facing, Kit.add, Kit.smooth, Kit.rgb
local M, BALL, TUBE, WHITE, BLACK, GOLD, WOOD, TAU = Kit.M, Kit.BALL, Kit.TUBE, Kit.WHITE, Kit.BLACK, Kit.GOLD, Kit.WOOD, Kit.TAU
local PLAIN, PI, ang = M.SmoothPlastic, math.pi, CFrame.Angles
local RED, JADE, CREAM, PALE, LAMP = rgb(200, 54, 44), rgb(34, 132, 118), rgb(226, 202, 164), rgb(196, 180, 154), rgb(255, 196, 104)
local SUN, PINK, SKY, MINT = rgb(250, 190, 60), rgb(250, 164, 188), rgb(92, 170, 214), rgb(140, 204, 160)
local GAY = { RED, SUN, SKY, WHITE, JADE, rgb(240, 128, 60), PINK }
local E, S, W, N = 0, PI / 2, PI, -PI / 2

-- The fighters keep the same even light from morning to night; the land round them changes.
local HOURS: { Scene.Light } = {
	{ clock = 8.7, bright = 1.5, expose = 0.05, ambient = rgb(132, 130, 138), outdoor = rgb(150, 152, 160), air = rgb(210, 230, 246), decay = rgb(186, 206, 222), haze = 1.3, density = 0.24, glare = 0.3, tint = rgb(255, 251, 242), sat = 0.12, contrast = 0.08 },
	{ clock = 15.7, bright = 1.7, expose = 0.05, ambient = rgb(138, 126, 122), outdoor = rgb(158, 146, 138), air = rgb(255, 226, 180), decay = rgb(232, 176, 128), haze = 1.5, density = 0.25, glare = 0.4, tint = rgb(255, 246, 230), sat = 0.14, contrast = 0.1 },
	{ clock = 18.65, bright = 1.9, expose = 0.12, ambient = rgb(126, 122, 150), outdoor = rgb(140, 140, 176), air = rgb(74, 96, 164), decay = rgb(64, 58, 120), haze = 1.3, density = 0.24, glare = 0, tint = rgb(248, 244, 255), sat = 0.14, contrast = 0.1 },
}
local EVERY = 40 -- seconds from one strike of the clock to the next
local now, struck, round = 0, -99, 1
local lit: { { p: Part, day: Color3, night: Color3, from: number } } = {}
-- Something that is lit from this round on. It only turns to neon then, so an ultimate leaves it alone.
local function lamp(p: Part, night: Color3?, from: number?): Part
	table.insert(lit, { p = p, day = p.Color, night = night or LAMP, from = from or 3 })
	return p
end
local function ringing(): number -- 0 to 1: how hard the bells swing
	local k = now % EVERY - 6
	return math.max(if k > 0 then smooth(0, 1.5, k) * (1 - smooth(5, 10, k)) else 0, 1 - smooth(4, 9, now - struck))
end
local function wind(): number -- a gust comes through every 17 seconds
	local k = now % 17
	return smooth(0, 1.5, k) * (1 - smooth(2.5, 6, k)) + Life.shake
end

---------------------------------------------------------------- Land
local function height(x: number, z: number, r: number): number
	if r < 81 then return 0.6 end
	local a = math.atan2(z, x)
	local n = math.noise(x * 0.03, z * 0.03, 4)
	if z > 0 and (r > 98 and r < 119 and math.abs(a - S) < 0.72 or math.abs(x) < 17 and r > 98) then return -9 end
	local h = 0.6 + smooth(112, 200, r) * (17 + n * 24)
	local west, north, east = 1 - smooth(0.66, 0.84, PI - math.abs(a)), 1 - smooth(0.6, 0.76, math.abs(a - N)), 1 - smooth(0.62, 0.78, math.abs(a) + n * 0.1)
	h = h * (1 - west) + (1 + smooth(170, 215, r) * (12 + n * 16)) * west
	local s = math.clamp((r - 105) / 13, 0, 7)
	h = h * (1 - north) + (0.6 + (s // 1 + smooth(0, 0.22, s % 1)) * 6) * north
	-- The valley: it drops away behind the road and climbs again in rice terraces on both sides
	local q = math.max(0, r - 116 + n * 12) / 100 * 11 * smooth(0.12, 0.5, math.abs(a))
	return h * (1 - east) + (0.6 - 13 * smooth(83, 92, r) + (q // 1 + smooth(0.66, 1, q % 1)) * 4.4) * east
end
local function top(x: number, z: number, h: number): Enum.Material
	local r, a = math.sqrt(x * x + z * z), math.atan2(z, x)
	if h < -5 then return if math.abs(a) < 0.8 then M.LeafyGrass else M.Sand end
	if r < 83 then return if r > 70 and r < 76 then M.Sandstone else M.Limestone end
	local n = math.noise(x * 0.05, z * 0.05, 9)
	if math.abs(a) < 0.7 then return if n > 0.1 then M.LeafyGrass else M.Grass end
	if PI - math.abs(a) < 0.72 and r < 168 then return M.Limestone end
	if math.abs(a - N) < 0.64 then return if math.abs(x) < 9 or r < 118 then M.Limestone elseif n > 0 then M.LeafyGrass else M.Grass end
	if math.abs(a - S) < 0.74 and r < 126 then return M.Limestone end
	return if n > 0 then M.LeafyGrass else M.Grass
end

---------------------------------------------------------------- Building blocks
-- A plank from one height and depth to another, seen from the front of cf.
local function slope(f: Instance, cf: CFrame, w: number, y0: number, z0: number, y1: number, z1: number, thick: number, c: Color3): Part
	local dy, dz = y1 - y0, z1 - z0
	return part(f, Vector3.new(w, thick, math.sqrt(dy * dy + dz * dz) + 0.3), cf * CFrame.new(0, (y0 + y1) / 2, (z0 + z1) / 2) * ang(math.atan2(-dy, dz), 0, 0), c, PLAIN)
end
-- A tiled roof that sweeps up in a curve, with turned-up corners. cf: the middle of its lower edge.
local function roof(f: Instance, cf: CFrame, w: number, d: number, h: number, c: Color3)
	slope(f, cf, w, 0, -d / 2, h * 0.36, -d * 0.24, 0.8, c); slope(f, cf, w * 0.88, h * 0.34, -d * 0.25, h, -0.3, 0.8, c:Lerp(WHITE, 0.08))
	part(f, Vector3.new(w * 0.96, h * 0.4, d * 0.5), cf * CFrame.new(0, h * 0.12, d * 0.02), c:Lerp(BLACK, 0.35), PLAIN); slope(f, cf, w * 0.88, h, 0.3, 0, d / 2, 0.8, c:Lerp(BLACK, 0.12))
	part(f, Vector3.new(w * 0.9, 0.9, 1.1), cf * CFrame.new(0, h + 0.3, 0), GOLD, PLAIN)
	for s = -1, 1, 2 do part(f, Vector3.new(w * 0.13, 0.7, 1.8), cf * CFrame.new(s * w * 0.54, w * 0.022, -d / 2 + 0.6) * ang(0, 0, s * 0.5), GOLD, PLAIN) end
end
local function box(f: Instance, cf: CFrame, w: number, h: number, d: number, x: number, y: number, z: number, c: Color3): Part return part(f, Vector3.new(w, h, d), cf * CFrame.new(x, y, z), c, PLAIN) end
-- Two boxes for somebody far away; they jump when the fight is good.
local function folk(f: Instance, places: { CFrame }, rng: Random)
	local list, mid = {}, Vector3.zero
	for i, cf in places do
		mid += cf.Position / #places
		local c = GAY[rng:NextInteger(1, #GAY)]
		list[i] = { cf = cf, a = part(f, Vector3.new(2, 3.2, 1.2), cf * CFrame.new(0, 1.6, 0), c, PLAIN), b = part(f, Vector3.new(1.3, 1.3, 1.3), cf * CFrame.new(0, 3.8, 0), rgb(232, 184, 144), PLAIN), late = rng:NextNumber(0, 3) }
	end
	local up = false
	Life.move(mid, 60, function(t, put)
		if Life.cheer <= 0 and not up then return end
		up = Life.cheer > 0
		for i, p in list do
			if i % 2 == 0 then continue end -- the calmer half
			local y = math.abs(math.sin(t * 6 + p.late)) * 1.9 * math.min(1, Life.cheer * 1.5)
			put(p.a, p.cf * CFrame.new(0, 1.6 + y, 0)); put(p.b, p.cf * CFrame.new(0, 3.8 + y, 0))
		end
	end)
end

---------------------------------------------------------------- West: the palace
local function clock(f: Instance, cf: CFrame, size: number)
	local flat = ang(0, PI / 2, 0)
	part(f, Vector3.new(1, size * 1.14, size * 1.14), cf * flat, GOLD, PLAIN, TUBE); lamp(part(f, Vector3.new(1.4, size, size), cf * flat, rgb(236, 224, 196), PLAIN, TUBE), rgb(255, 226, 160))
	part(f, Vector3.new(1.7, size * 0.42, size * 0.42), cf * flat, JADE, PLAIN, TUBE)
	for k = 1, 12 do part(f, Vector3.new(if k % 3 == 0 then 1.1 else 0.6, size * 0.1, 0.4), cf * ang(0, 0, k / 12 * TAU) * CFrame.new(0, size * 0.42, -0.8), RED, PLAIN) end
	local long, short, sun = box(f, cf, 0.9, size * 0.42, 0.4, 0, 0, -1.3, rgb(60, 40, 44)), box(f, cf, 1.4, size * 0.29, 0.4, 0, 0, -1.1, rgb(60, 40, 44)), part(f, Vector3.new(0.5, 2.6, 2.6), cf, GOLD, PLAIN, TUBE)
	sun.CFrame = cf * CFrame.new(0, 0, -1.5) * flat
	-- When the clock strikes, five masters step out of one door below it and go in at the other.
	local walk = {}
	for k = 1, 5 do walk[k] = { a = box(f, cf, 1.9, 3, 1.4, 0, -size * 0.7, 3, GAY[k]), b = part(f, Vector3.new(1.5, 1.5, 1.5), cf, GOLD, PLAIN, BALL) } end
	Life.move(cf.Position, 14, function(t, put)
		put(long, cf * ang(0, 0, -(t * 2 // 1 / 2) * TAU / 40) * CFrame.new(0, size * 0.19, -1.4)); put(short, cf * ang(0, 0, -t * TAU / 480) * CFrame.new(0, size * 0.12, -1.2))
		local k = if now - struck < 11 then now - struck else now % EVERY - 6
		for i, w in walk do
			local u = k / 9 - i * 0.05
			local out = u > 0 and u < 1
			local p = cf * CFrame.new((math.clamp(u, 0, 1) - 0.5) * size * 1.36, -size * 0.71 + math.abs(math.sin(k * 5 + i)) * 0.4, if out then -2.6 else 3) * ang(0, math.sin(k * 2.5 + i), 0)
			put(w.a, p); put(w.b, p * CFrame.new(0, 2.2, 0))
		end
	end)
end
local function belfry(f: Instance, cf: CFrame, late: number)
	box(f, cf, 14, 25, 14, 0, 12, 0, CREAM)
	for s = -1, 1, 2 do box(f, cf, 1.6, 25, 0.8, s * 6.4, 12, -7, RED); box(f, cf, 0.8, 25, 1.6, s * 7, 12, 6.4, RED) end
	for y = 0, 1 do lamp(box(f, cf, 4.4, 5, 0.5, 0, 8.5 + y * 9, -7.1, rgb(92, 116, 128)), nil, 3 - y) end
	box(f, cf, 17, 1.4, 17, 0, 25, 0, GOLD)
	for x = -1, 1, 2 do for z = -1, 1, 2 do box(f, cf, 1.3, 11, 1.3, x * 6, 31, z * 6, RED) end end
	roof(f, cf * CFrame.new(0, 36.4, 0), 21, 20, 8, JADE); part(f, Vector3.new(2.4, 2.4, 2.4), cf * CFrame.new(0, 46, 0), GOLD, PLAIN, BALL)
	local bell, crown, lip, tongue = part(f, Vector3.new(5, 6.4, 6.4), cf, GOLD, PLAIN, TUBE), part(f, Vector3.new(6.4, 5, 6.4), cf, GOLD, PLAIN, BALL), part(f, Vector3.new(0.9, 7.8, 7.8), cf, rgb(180, 124, 52), PLAIN, TUBE), part(f, Vector3.new(1.6, 1.6, 1.6), cf, rgb(90, 62, 50), PLAIN, BALL)
	local up = ang(0, 0, PI / 2)
	Life.move((cf * CFrame.new(0, 30, 0)).Position, 9, function(t, put)
		local a = math.sin(t * 3.1 + late) * (0.04 + ringing() * 0.72)
		local hang = cf * CFrame.new(0, 36, 0) * ang(0, 0, a)
		put(crown, hang * CFrame.new(0, -2.6, 0)); put(bell, hang * CFrame.new(0, -5, 0) * up); put(lip, hang * CFrame.new(0, -7.6, 0) * up)
		put(tongue, hang * CFrame.new(0, -5, 0) * ang(0, 0, a * 0.5) * CFrame.new(0, -3.6, 0))
	end)
end
local function palace(f: Instance, o: Vector3, rng: Random)
	local c = facing(o, W, 142, 1)
	box(f, c, 52, 15, 26, 0, 7, 0, PALE); box(f, c, 54, 1.2, 28, 0, 14.6, 0, GOLD); box(f, c, 13, 12, 1, 0, 6, -12.9, rgb(70, 38, 40))
	for s = -1, 1, 2 do box(f, c, 5.4, 11.4, 0.8, s * 6.6, 5.7, -13.6, RED); box(f, c, 1, 1, 0.6, s * 4.8, 6, -14, GOLD); for k = 0, 1 do box(f, c, 5, 10, 0.5, s * (14 + k * 7.4), 8, -13.2, if k == 0 then RED else JADE) end end
	box(f, c, 42, 9.4, 18, 0, 19.6, 0, RED)
	for x = -3, 3 do box(f, c, 1.4, 9.4, 1.4, x * 6.8, 19.6, -10.6, rgb(150, 36, 34)) end
	for x = -3, 2 do lamp(box(f, c, 4, 5.6, 0.5, x * 6.8 + 3.4, 19.4, -9.1, CREAM)) end
	roof(f, c * CFrame.new(0, 24.2, 0), 60, 32, 6.6, JADE); box(f, c, 28, 23, 15, 0, 37, 0, CREAM)
	for s = -1, 1, 2 do box(f, c, 2, 23, 1.4, s * 13.4, 37, -7.6, RED); lamp(box(f, c, 3, 4.4, 0.5, s * 11.4, 28.6, -8.2, rgb(70, 38, 40))) end
	box(f, c, 29, 0.9, 6, 0, 26.6, -9, GOLD); clock(f, c * CFrame.new(0, 39.6, -8), 16.5)
	roof(f, c * CFrame.new(0, 48.4, 0), 38, 24, 7.4, JADE); part(f, Vector3.new(3, 3, 3), c * CFrame.new(0, 57.4, 0), GOLD, PLAIN, BALL)
	-- The great stair with its red carpet
	for k = 0, 6 do
		local r = 101 + k * 4
		part(f, Vector3.new(24, 2 + k, 4.2), facing(o, W, r, 1 + k * 0.5), PALE:Lerp(WHITE, k % 2 * 0.2), PLAIN); part(f, Vector3.new(8, 2 + k, 4.3), facing(o, W, r, 1.12 + k * 0.5), RED, PLAIN)
	end
	local guests = {}
	for s = -1, 1, 2 do
		belfry(f, facing(o, W + s * 0.33, 137, 1), s)
		-- A curved gallery on either side
		for k = 0, 5 do
			local g = facing(o, W + s * (0.17 + k * 0.094), 117, 1)
			box(f, g, 11.4, 15, 2, 0, 7.5, 0, if k % 2 == 0 then CREAM else rgb(222, 176, 134)); box(f, g, 1.6, 15, 2.6, -5.4, 7.5, -0.6, RED)
			lamp(box(f, g, 5.6, 5, 0.5, 0, 10.6, -1.1, rgb(92, 116, 128)), nil, if k % 2 == 0 then 2 else 3); box(f, g, 11.4, 0.8, 0.8, 0, 14.4, -1.4, GOLD)
			slope(f, g, 12.4, 15, -5, 19.4, 1, 0.8, JADE); slope(f, g, 11.4, 19.4, 1, 15, 6, 0.8, JADE); box(f, g, 11.8, 0.8, 1, 0, 19.6, 1, GOLD); box(f, g, 9.6, 1.8, 2.4, 0, 7, -2, RED)
			for x = -1, 1, 2 do table.insert(guests, g * CFrame.new(x * 2.2, 6.6, -1.9)) end
		end
	end
	folk(f, guests, rng)
end

---------------------------------------------------------------- South: the canal
local function watergate(f: Instance, cf: CFrame)
	for s = -1, 1, 2 do box(f, cf, 5, 17, 14, s * 10, 5, 0, PALE) end
	box(f, cf, 25, 5, 14, 0, 14, 0, PALE:Lerp(BLACK, 0.08)); box(f, cf, 15, 16, 1, 0, 5, 3, rgb(52, 48, 58)); roof(f, cf * CFrame.new(0, 16.6, 0), 30, 19, 5.5, rgb(206, 98, 58))
end
local function canal(f: Instance, o: Vector3, rng: Random)
	-- The bridge: slabs side by side, hollow below in a half circle
	local b = facing(o, S, 142, 0)
	local function deck(x: number): number return 28 - (x / 46) ^ 2 * 23 end
	for i = -11, 11 do
		local x = i * 4
		local low = if math.abs(x) < 17.5 then 20 * math.sqrt(1 - (x / 17.8) ^ 2) - 1.5 else -9
		box(f, b, 4.1, deck(x) - low, 11, x, (deck(x) + low) / 2, 0, if i % 2 == 0 then rgb(236, 220, 194) else CREAM)
		if i < 11 then
			local d = deck(x + 4) - deck(x)
			part(f, Vector3.new(4.5, 0.9, 1), b * CFrame.new(x + 2, (deck(x) + deck(x + 4)) / 2 + 2.6, -5.4) * ang(0, 0, math.atan2(d, 4)), RED, PLAIN)
		end
		if i % 2 == 0 then lamp(box(f, b, 1.2, 4, 1.4, x, deck(x) + 1.5, -5.4, GOLD), nil, 2) end
	end
	for k = 0, 12 do
		local a = k / 12 * PI
		part(f, Vector3.new(2.4, 5, 1.4), b * CFrame.new(math.cos(a) * 18.4, math.sin(a) * 20.4 - 1, -5.8) * ang(0, 0, a - PI / 2) * ang(0, 0, PI / 2), if k % 2 == 0 then rgb(236, 190, 120) else rgb(214, 158, 92), PLAIN)
	end
	for _, x in { -32, -24, 24, 32 } do box(f, b, 3, 7, 0.3, x, deck(x) - 5, -5.8, if x % 3 == 0 then JADE else RED) end
	-- A little pavilion on its crown
	for s = -1, 1, 2 do box(f, b, 1, 8, 1, s * 7, 32, -3.4, RED); lamp(part(f, Vector3.new(2, 2.4, 2), b * CFrame.new(s * 4.4, 33.4, -4.6), RED, PLAIN, BALL), rgb(255, 130, 70)) end
	roof(f, b * CFrame.new(0, 36, 0), 21, 15, 6.4, JADE)
	local on = {}
	for _, x in { -34, -28, -23, -17, -12, -2, 2, 11, 16, 21, 27, 33 } do table.insert(on, b * CFrame.new(x, deck(x), -3)) end
	folk(f, on, rng); watergate(f, facing(o, S, 219, 0))
	for s = -1, 1, 2 do
		local p = o + at(S + s * 0.7, 108)
		watergate(f, CFrame.lookAt(p, o + at(S + s * 0.6, 108)))
	end
	-- Barges come from the far gate, pass under the bridge and turn to the side gates.
	local function soft(x: number): number return 8 * math.log(1 + math.exp(x / 8)) end
	for i = 1, 4 do
		local side, c = if i % 2 == 0 then 1 else -1, ({ RED, SUN, SKY, JADE })[i]
		local function way(s: number): Vector3
			local r = 108 + soft(111 - s)
			return o + at(S + side * (soft(s - 111) / 108 + 5 / r), r, -1.2)
		end
		local set = {
			{ box(f, b, 6, 2.2, 13, 0, -4, 40, rgb(136, 84, 56)), CFrame.new(0, 0.6, 0) }, { box(f, b, 4.6, 1.8, 4.6, 0, -4, 40, rgb(136, 84, 56)), CFrame.new(0, 1.4, -7.6) * ang(0.36, 0, 0) },
			{ box(f, b, 4.6, 1.8, 4, 0, -4, 40, rgb(136, 84, 56)), CFrame.new(0, 1.4, 7.4) * ang(-0.36, 0, 0) }, { box(f, b, 5.4, 4, 5.6, 0, -4, 40, CREAM), CFrame.new(0, 3.4, 2.4) },
			{ box(f, b, 7, 0.8, 7.4, 0, -4, 40, c), CFrame.new(0, 5.8, 2.4) }, { box(f, b, 3.4, 2.4, 3.4, 0, -4, 40, GAY[i + 2]), CFrame.new(0, 2.8, -3.2) }, { lamp(box(f, b, 1.4, 1.8, 1.4, 0, -4, 40, RED), nil), CFrame.new(0, 5, -8.6) },
		}
		Life.move(o + at(S, 150), 90, function(t, put)
			local s = (t * 4.6 + i * 47) % 188
			local cf = CFrame.lookAt(way(s), way(s + 1)) * ang(math.sin(t * 0.9 + i) * 0.02, 0, math.sin(t * 1.2 + i * 2) * 0.035)
			for _, e in set do put(e[1] :: Part, cf * (e[2] :: CFrame)) end
		end)
	end
	-- The mill and its wheel
	local m = facing(o, S + 0.42, 122, 1)
	local hub = m * CFrame.new(0, 12, 8.5 - 17)
	box(f, m, 26, 17, 13, 0, 8, 9, CREAM)
	for x = -2, 2 do box(f, m, 1.1, 17, 0.6, x * 6.2, 8, 2.3, rgb(120, 70, 52)) end
	roof(f, m * CFrame.new(0, 16.6, 9), 33, 20, 9, rgb(206, 98, 58)); part(f, Vector3.new(9, 2.4, 2.4), hub * CFrame.new(0, 0, 4) * ang(0, PI / 2, 0), WOOD, PLAIN, TUBE)
	local wheel = {}
	local dark = rgb(140, 84, 54)
	for k = 1, 12 do
		local a = ang(0, 0, k / 12 * TAU)
		if k <= 6 then table.insert(wheel, { p = box(f, hub, 0.8, 22, 0.8, 0, 0, 0, dark), cf = a }) end
		table.insert(wheel, { p = box(f, hub, 6.6, 1, 1, 0, 0, 0, rgb(198, 132, 78)), cf = a * CFrame.new(0, 10.8, -1.6) })
		table.insert(wheel, { p = box(f, hub, 0.6, 3.6, 4.6, 0, 0, 0, dark), cf = a * CFrame.new(0, 12, 0) })
	end
	Life.move(hub.Position, 15, function(t, put)
		local spin = hub * ang(0, 0, t * 0.42)
		for _, e in wheel do put(e.p, spin * e.cf) end
	end)
	-- An aqueduct brings the water that falls onto the wheel
	for x = 0, 1 do
		box(f, m, 3.4, 27, 4, -13.6 - x * 11, 11, -8, PALE); box(f, m, 11.4, 2.6, 4.4, -14.8 - x * 11, 25.4, -8, if x == 0 then CREAM else PALE)
		box(f, m, 8, 2, 3.4, -19 - x * 11, 23.2, -8, PALE:Lerp(BLACK, 0.12))
	end
	Kit.fall(f, m * CFrame.new(-7.4, 0, -9), 4.6, 26)
end

---------------------------------------------------------------- North: the market
local WALLS = { rgb(250, 226, 186), rgb(244, 178, 148), rgb(168, 212, 196), rgb(250, 206, 120), rgb(172, 204, 226), rgb(238, 160, 160) }
local function awning(f: Instance, cf: CFrame, w: number, y: number, z: number, c: Color3)
	for k = -2, 2 do slope(f, cf * CFrame.new(k * w / 5, 0, 0), w / 5, y - 1.8, z - 3.8, y, z, 0.35, if k % 2 == 0 then c else WHITE) end
end
local function shop(f: Instance, cf: CFrame, i: number, seats: { CFrame })
	local w, tall = 13, if i % 3 == 0 then 18 else 13.5
	box(f, cf, w, tall + 3, 10, 0, tall / 2 - 1.5, 5, WALLS[i % #WALLS + 1])
	if i <= 6 then -- further up the hill nobody sees the shop below its balcony
		box(f, cf, w * 0.8, 5, 0.6, 0, 2.7, -0.1, rgb(112, 66, 56)); box(f, cf, w * 0.8, 1.8, 2, 0, 1, -1.4, rgb(176, 112, 70))
		for x = -1, 1 do box(f, cf, 2.6, 1, 1.4, x * 3.2, 2.3, -1.4, GAY[(i + x) % #GAY + 1]) end
		awning(f, cf, w, 7.4, 0, GAY[i * 3 % #GAY + 1])
	end
	box(f, cf, w * 0.9, 0.6, 3.4, 0, 8, -1.6, rgb(150, 88, 60)); box(f, cf, w * 0.9, 0.5, 0.4, 0, 10.2, -3.1, RED)
	for x = -1, 1, 2 do lamp(box(f, cf, 3, 3.6, 0.4, x * 3.3, 10.8, -0.1, rgb(92, 116, 128)), nil, 2 + (i + x) // 1 % 2) end
	if tall > 14 then lamp(box(f, cf, 7, 2.4, 0.4, 0, 15.4, -0.1, rgb(92, 116, 128))) end
	roof(f, cf * CFrame.new(0, tall, 5), w + 3.4, 15, 5.4, if i % 2 == 0 then rgb(206, 98, 58) else rgb(70, 112, 142))
	if i % 4 ~= 1 then table.insert(seats, cf * CFrame.new(i % 3 - 1, 8.3, -1.6)) end
end
local function market(f: Instance, o: Vector3, rng: Random)
	local seats, i = {}, 0
	for row = 0, 2 do
		local r = 112 + row * 26
		for s = -1, 1, 2 do
			for k = 0, 2 do
				i += 1
				shop(f, facing(o, N + s * (16 + k * 15.4 + row * 1.5) / r, r, 0.6 + row * 12), i, seats)
			end
		end
	end
	folk(f, seats, rng)
	-- The stairs of the main street
	for k = 1, 7 do for j = 0, 2 do part(f, Vector3.new(16, 2.6, 3), facing(o, N, 101.5 + k * 13 + j * 2.4 - 1, k * 6 - 5 + j * 2), if j % 2 == 0 then PALE else CREAM, PLAIN) end end
	-- The old ginkgo at the head of the street
	local t = facing(o, N, 204, 42)
	local leaf = rgb(252, 196, 52)
	part(f, Vector3.new(7, 24, 7), t * CFrame.new(0, 8, 0) * ang(0, 0.5, 0.05), WOOD, PLAIN)
	for s = -1, 1, 2 do part(f, Vector3.new(4, 20, 4), t * CFrame.new(s * 7, 16, 0) * ang(0, 0, s * -0.75), WOOD, PLAIN) end
	for k = 0, 12 do
		local a, ring = k * 2.4, math.sqrt(k / 12)
		local size = 21 - ring * 6
		part(f, Vector3.new(size, size * 0.72, size), t * CFrame.new(math.cos(a) * ring * 20, 29 - ring * ring * 9 + k % 3, math.sin(a) * ring * 11), leaf:Lerp(if k % 2 == 0 then WHITE else rgb(236, 142, 40), 0.1 + k % 3 * 0.09), PLAIN, BALL)
	end
	-- Lanterns across the street, swinging
	for k = 0, 3 do
		local cf = facing(o, N, 109 + k * 26 - (if k == 0 then 0 else 1), 12.5 + k * 12)
		local list = {}
		for x = -2, 2 do list[x + 3] = lamp(part(f, Vector3.new(2.2, 2.7, 2.2), cf, if x % 2 == 0 then RED else SUN, PLAIN, BALL), if x % 2 == 0 then rgb(255, 104, 62) else LAMP, 2) end
		box(f, cf, 19, 0.2, 0.2, 0, 1.4, 0, WOOD)
		Life.move(cf.Position, 11, function(time, put)
			for x, p in list do put(p, cf * CFrame.new((x - 3) * 3.6, 1.4, 0) * ang(math.sin(time * 1.6 + x + k) * (0.12 + wind() * 0.4), 0, 0) * CFrame.new(0, -1.7, 0)) end
		end)
	end
	-- People walking up and down the street
	local walk = {}
	for k = 1, Quality.n(8) do walk[k] = { a = box(f, CFrame.new(o), 1.9, 3.2, 1.3, 0, -9, -110, GAY[k % #GAY + 1]), b = box(f, CFrame.new(o), 1.4, 1.4, 1.4, 0, -9, -110, rgb(226, 176, 134)), from = k * 0.37, x = (k % 5 - 2) * 2.4 } end
	Life.move(o + at(N, 145, 20), 55, function(time, put)
		for k, p in walk do
			local u = math.abs((p.from + time * 0.011 * (1 + k % 3 * 0.3)) % 2 - 1)
			local r = 101 + u * 88
			local s = math.max(0, (r - 101) / 13)
			local cf = facing(o, N + p.x / r, r, 0.8 + (s // 1 + smooth(0.45, 1, s % 1)) * 6 + math.abs(math.sin(time * 6 + k)) * 0.3)
			put(p.a, cf * CFrame.new(0, 1.7, 0)); put(p.b, cf * CFrame.new(0, 4, 0))
		end
	end)
	-- Food stalls on the plaza; three of them steam
	for k = 0, 5 do
		local cf = facing(o, N + (k - 2.5) * 0.19, 94, 0.6)
		local c = GAY[k + 1]
		for s = -1, 1, 2 do box(f, cf, 0.6, 7.6, 0.6, s * 4.6, 3.8, 1, WOOD) end
		box(f, cf, 10, 2.6, 3, 0, 1.3, -0.4, rgb(186, 118, 72))
		awning(f, cf, 11, 8, 1.6, c)
		slope(f, cf, 11, 8, 1.6, 6.8, 4.4, 0.35, c)
		if k % 2 == 0 then
			local pot = part(f, Vector3.new(1.6, 3, 3), cf * CFrame.new(1, 3.3, -0.4) * ang(0, 0, PI / 2), rgb(92, 88, 100), PLAIN, TUBE)
			local e = smoke(pot, "smoke_main.dds", WHITE, rgb(236, 236, 240), 6, 2.2, 2.6, 4.5, 0, 0.45)
			e.EmissionDirection, e.Acceleration = Enum.NormalId.Right, Vector3.new(0.8, 0.6, 0)
		else for x = -1, 1 do part(f, Vector3.new(1.9, 1.6, 1.9), cf * CFrame.new(x * 2.6, 3.2, -0.6), GAY[(k + x) % #GAY + 1], PLAIN, BALL) end end
	end
end

---------------------------------------------------------------- East: the valley
local function valley(f: Instance, o: Vector3, rng: Random)
	-- Needle mountains
	for _, k in { { -0.56, 214, 66, 15 }, { -0.4, 232, 78, 13 }, { -0.23, 214, 50, 11 }, { -0.1, 244, 84, 15 }, { 0.05, 226, 40, 10 }, { 0.3, 236, 74, 14 }, { 0.42, 212, 54, 11 }, { 0.58, 226, 72, 15 } } do
		local p, tall, wide = o + at(k[1], k[2]), k[3], k[4]
		-- Ledge upon ledge, each a little to one side, with bushes on them
		for j = 0, 6 do
			local u = j / 6
			local off = at(j * 2.3 + k[1] * 20, wide * 0.1)
			local wall = wide * (1.12 - u * u * 0.55 + j % 2 * 0.05)
			add("cylinder", CFrame.new(p + off + Vector3.new(0, -14 + (tall + 8) * u, 0)), (tall + 8) / 6 + 1, wall, M.Slate)
			if j > 1 then add("ball", p + off + at(j * 2.6 + 2.4, wall * 0.75, -10 + (tall + 8) * (u + 0.05)), wide * 0.36, M.LeafyGrass) end
		end
		add("ball", p + Vector3.new(0, tall - 2, 0), wide * 0.62, M.LeafyGrass)
		add("ball", p + at(k[1] * 30, wide * 0.4, tall - 6), wide * 0.5, M.Grass)
	end
	for s = -1, 1, 2 do
		local mist = part(f, Vector3.new(90, 4, 30), facing(o, s * 0.26, 178, -2), WHITE, PLAIN)
		mist.Transparency = 1
		smoke(mist, "smoke_main.dds", WHITE, rgb(226, 236, 246), 46, 0.9, 12, 1.2, 0, 0.5)
		-- Water stands in the rice fields
		for k = 2, 7 do
			for j = 0, 2 do
				local a = s * (0.31 + j * 0.115 + k % 2 * 0.03)
				local x = 116 + (k + 0.32) / 11 * 100 / smooth(0.12, 0.5, math.abs(a))
				if x > 206 then continue end
				local p = at(a, x)
				local r = x - math.noise(p.X * 0.03, p.Z * 0.03, 4) * 12
				part(f, Vector3.new(r * 0.1, 0.5, 5), facing(o, a, r, height(p.X, p.Z, r) + 0.7), if (k + j) % 3 == 0 then rgb(168, 214, 110) else rgb(168, 216, 236), PLAIN)
			end
		end
	end
	-- The road along the edge, between two gatehouses
	for k = -9, 9 do
		local g = facing(o, k * 0.076, 94, 0)
		box(f, g, 7.5, 5, 8, 0, 0, 0, if k % 2 == 0 then PALE else CREAM); box(f, g, 7.2, 0.6, 0.7, 0, 4, 3.6, RED)
		if k % 2 == 0 then box(f, g, 1.1, 2.6, 1.1, 0, 3.4, 3.6, GOLD) end
	end
	for s = -1, 1, 2 do
		local g = CFrame.lookAt(o + at(s * 0.78, 94), o + at(s * 0.6, 94))
		local inner = g * ang(0, s * PI / 2, 0)
		box(f, g, 14, 19, 13, 0, 9, 0, RED); box(f, g, 9, 9, 0.6, 0, 6.6, -6.5, rgb(70, 38, 40)); box(f, g, 15, 1.2, 14, 0, 13.6, 0, GOLD)
		for x = -1, 1 do lamp(box(f, inner, 2.4, 3, 0.5, x * 4, 16.2, -7.1, CREAM), nil, 2) end
		for x = -1, 1, 2 do box(f, inner, 3, 10, 0.4, x * 3.4, 7.6, -7.1, if x == s then SUN else CREAM) end
		roof(f, g * CFrame.new(0, 18.4, 0), 21, 19, 7, JADE)
	end
	-- The procession: flags and lanterns, a paper carp on a cart, more flags
	local list: { { p: Part, back: number, cf: CFrame, late: number } } = {}
	local function carry(back: number, w: number, h: number, d: number, cf: CFrame, c: Color3, shape: Enum.PartType?): Part
		local p = part(f, Vector3.new(w, h, d), CFrame.new(o + at(0.78, 94, 6)), c, PLAIN, shape)
		table.insert(list, { p = p, back = back, cf = cf, late = back * 1.7 })
		return p
	end
	for k = 1, 9 do
		local back = if k <= 5 then k * 4.6 else k * 4.6 + 20
		carry(back, 2, 3.4, 1.3, CFrame.new(0, 1.7, 0), if k % 2 == 0 then RED else SUN); carry(back, 1.3, 1.3, 1.3, CFrame.new(0, 4.1, 0), rgb(226, 176, 134))
		if k % 3 == 0 then lamp(carry(back, 2, 2.4, 2, CFrame.new(0, 8, -1), RED, BALL), rgb(255, 120, 66), 2) else carry(back, 0.2, 5, 2.6, CFrame.new(0, 8, 0.4), GAY[k % #GAY + 1]) end
		carry(back, 0.35, 7, 0.35, CFrame.new(0, 5.4, -1), WOOD)
	end
	local koi = rgb(250, 120, 56)
	carry(35, 6, 1.4, 14, CFrame.new(0, 2, 0), rgb(150, 88, 60))
	for x = -1, 1, 2 do carry(35, 0.7, 3, 3, CFrame.new(x * 3.2, 1.5, -4), GOLD, TUBE); carry(35, 0.7, 3, 3, CFrame.new(x * 3.2, 1.5, 4), GOLD, TUBE) end
	lamp(carry(35, 6, 6.8, 14, CFrame.new(0, 6.8, 0), koi, BALL), rgb(255, 138, 60)); carry(35, 5.4, 5.6, 5.6, CFrame.new(0, 6.9, -4.4), WHITE, BALL)
	carry(35, 5.7, 5, 4.4, CFrame.new(0, 7.8, 2.6), WHITE, BALL); carry(35, 2, 2.6, 4, CFrame.new(0, 7, 7.4), koi)
	for x = -1, 1, 2 do
		carry(35, 0.6, 5.4, 3, CFrame.new(0, 7 + x * 2, 10.4) * ang(x * -0.6, 0, 0), SUN); carry(35, 0.5, 1.7, 1.7, CFrame.new(x * 2.4, 7.8, -5.4), rgb(40, 34, 44), TUBE)
		carry(35, 3.4, 0.4, 2.4, CFrame.new(x * 3.8, 5.4, -1) * ang(0, x * -0.5, x * -0.5), SUN)
	end
	carry(35, 0.7, 3, 6, CFrame.new(0, 10.4, 0) * ang(-0.15, 0, 0), SUN)
	Life.move(o + at(0, 94), 74, function(t, put)
		local s = t * 3.4 % 300 - 74
		for _, e in list do
			local a = math.clamp((s - e.back) / 94, -0.8, 0.8)
			local bob = if e.back == 35 then math.sin(t * 1.6) * 0.15 else math.abs(math.sin(t * 5 + e.late)) * 0.3
			put(e.p, facing(o, a, 94, 2.5 + bob) * ang(0, PI / 2 + (if e.back == 35 then math.sin(t * 1.6 + e.cf.Z * 0.3) * 0.07 else 0), 0) * e.cf)
		end
	end)
	-- Paper balloons drift over the valley, each with its little fire
	for i = 1, 6 do
		local c, size = ({ RED, SUN, WHITE, SKY, PINK, MINT })[i], 12 + i % 3 * 2.5
		local z = CFrame.new(o)
		local bag, band, neck, basket = part(f, Vector3.new(size, size * 1.1, size), z, c, PLAIN, BALL), part(f, Vector3.new(size * 0.2, size * 1.02, size * 1.02), z, if i == 3 then RED else CREAM, PLAIN, TUBE), part(f, Vector3.new(size * 0.4, size * 0.56, size * 0.56), z, c:Lerp(BLACK, 0.1), PLAIN, TUBE), part(f, Vector3.new(2.6, 2.2, 2.6), z, WOOD, PLAIN)
		lamp(bag, c:Lerp(LAMP, 0.55)); lamp(neck, LAMP)
		Life.move(o + at(0, 160, 34), 100, function(t, put)
			local k = t * 0.012 + i * 1.047
			local p = o + at(math.sin(k) * 0.66, 158 + math.cos(k) * 32 + i % 2 * 8, 27 + i * 3.4 + math.sin(t * 0.23 + i * 2) * 3)
			local cf = CFrame.new(p) * ang(math.sin(t * 0.5 + i) * 0.05, t * 0.08, math.cos(t * 0.43 + i) * 0.05)
			local up = ang(0, 0, PI / 2)
			put(bag, cf); put(band, cf * up); put(neck, cf * CFrame.new(0, -size * 0.48, 0) * up); put(basket, cf * CFrame.new(0, -size * 0.95, 0))
		end)
	end
end

---------------------------------------------------------------- What hangs and flies
-- Little flags on a line, fluttering; a gust lifts them.
local function pennants(f: Instance, a: Vector3, b: Vector3, n: number)
	local cf, long = CFrame.lookAt(a, b), (b - a).Magnitude
	local list = {}
	for k = 1, n do list[k] = part(f, Vector3.new(0.15, 2.6, 2), cf, GAY[k % #GAY + 1], PLAIN) end
	Life.move(a:Lerp(b, 0.5), long / 2, function(t, put)
		local g = wind()
		for k, p in list do
			local u = k / (n + 1)
			put(p, cf * CFrame.new(0, -math.sin(u * PI) * 3.4, -u * long) * ang(0, 0, math.sin(t * (2.4 + g * 3) + k * 0.8) * (0.2 + g * 0.35) + g * 0.5) * CFrame.new(0, -1.3, 0))
		end
	end)
end
-- A tall flag on a pole; its cloth runs in waves.
local function banner(f: Instance, foot: CFrame, c: Color3, phase: number)
	box(f, foot, 0.4, 17, 0.4, 0, 8, 0, WOOD); part(f, Vector3.new(1.2, 1.2, 1.2), foot * CFrame.new(0, 17, 0), GOLD, PLAIN, BALL)
	local cloth = { box(f, foot, 1.8, 10, 0.16, 0, 9, 0, c), box(f, foot, 1.8, 10, 0.16, 0, 9, 0, WHITE), box(f, foot, 1.2, 10, 0.16, 0, 9, 0, c) }
	Life.move((foot * CFrame.new(2, 10, 0)).Position, 9, function(t, put)
		local cf, g = foot * CFrame.new(0.2, 11, 0), wind()
		for k, p in cloth do
			cf *= ang(0, math.sin(t * (2.6 + g) + phase - k) * (0.2 + g * 0.22), 0) * CFrame.new(p.Size.X / 2, 0, 0)
			put(p, cf)
			cf *= CFrame.new(p.Size.X / 2, 0, 0)
		end
	end)
end
-- Pigeons peck about on the plaza. A heavy blow or the bells send them up; they circle and come down again.
local function pigeons(f: Instance, o: Vector3, rng: Random)
	for g = 1, 5 do
		local mid = o + at(({ 0.5, 1.15, 2.72, 3.6, 5.3 })[g], 74, 0.6)
		local list, up = {}, -99
		for k = 1, Quality.n(4) do
			local c = if rng:NextNumber() < 0.4 then WHITE else rgb(142, 152, 176)
			local z = CFrame.new(mid)
			list[k] = { body = part(f, Vector3.new(0.8, 0.9, 1.7), z, c, PLAIN), l = part(f, Vector3.new(1.7, 0.15, 1), z, c, PLAIN), r = part(f, Vector3.new(1.7, 0.15, 1), z, c:Lerp(BLACK, 0.1), PLAIN), home = at(k * 1.5, rng:NextNumber(1.5, 6)), turn = rng:NextNumber(0, TAU), late = rng:NextNumber(0, 0.7), high = rng:NextNumber(11, 23) }
		end
		local function fly() if now - up > 9 then up = now end end
		for _, kind in { "heavy", "ko", "ult", "end" } do Life.on(kind, fly) end
		Life.move(mid + Vector3.new(0, 10, 0), 26, function(t, put)
			local first = now % EVERY - 7
			if first > 0 and first < 0.5 then fly() end
			for _, b in list do
				local k = (now - up - b.late) / 8
				local cf, flap
				if k > 0 and k < 1 then
					local air = smooth(0, 0.25, k) * (1 - smooth(0.72, 1, k))
					local function spot(u: number): Vector3 return mid + b.home * (1 - air) + at(b.turn + u * TAU * 2, 15 * air, 0.5 + b.high * air) end
					cf = CFrame.lookAt(spot(k), spot(k + 0.01) + at(b.turn, 0.2)) -- the bit extra gives a direction also on the ground
					flap = math.sin(t * 24 + b.turn) * 0.9
				else
					local peck = math.max(0, math.sin(t * 2.3 + b.turn * 3)) ^ 4
					cf = CFrame.new(mid + b.home + Vector3.new(0, 0.5, 0)) * ang(0, b.turn + math.sin(t * 0.4 + b.turn) * 0.8, 0) * ang(-peck * 0.7, 0, 0)
					flap = -1.35
				end
				put(b.body, cf); put(b.l, cf * CFrame.new(-0.35, 0.3, 0) * ang(0, 0, -flap) * CFrame.new(-0.8, 0, 0)); put(b.r, cf * CFrame.new(0.35, 0.3, 0) * ang(0, 0, flap) * CFrame.new(0.8, 0, 0))
			end
		end)
	end
end
-- Heaped white clouds sail slowly round; they turn blue in the evening.
local function clouds(f: Instance, o: Vector3)
	local all, turn = {}, 0
	Life.move(o, 1000, function() turn = (turn + 1) % 7 end)
	for i = 1, 7 do
		local set = {}
		for k = 1, 4 do
			local s = ({ 44, 30, 26, 20 })[k]
			set[k] = { p = part(f, Vector3.new(s, s * 0.42, s * 0.6), CFrame.new(o), WHITE, PLAIN, if k == 1 then nil else BALL), cf = CFrame.new(({ 0, -12, 11, 1 })[k], ({ 0, 6, 5, 11 })[k], 0) }
			set[k].p.Size = if k == 1 then Vector3.new(46, 7, 18) else Vector3.new(s, s * 0.7, s * 0.7)
			table.insert(all, set[k].p)
		end
		local a0, high = i * TAU / 7 + i % 2 * 0.3, 66 + i * 5 % 4 * 9
		Life.move(o, 1000, function(t, put)
			if turn ~= i - 1 then return end -- so slow that one cloud a frame will do
			local cf = facing(o, a0 + t * 0.0035, 262, high)
			for _, c in set do put(c.p, cf * c.cf) end
		end)
	end
	Life.on("round", function() for _, p in all do p.Color = ({ WHITE, rgb(255, 240, 220), rgb(104, 116, 176) })[round] end end)
end
-- Leaves fall all day. In the afternoon a sun shower passes now and then, and a rainbow follows it.
local function weather(f: Instance, o: Vector3)
	local function above(cf: CFrame, x: number, z: number): Part
		local p = part(f, Vector3.new(x, 1, z), cf, WHITE, PLAIN)
		p.Transparency = 1
		return p
	end
	local leaves = {}
	for i, c in { rgb(255, 206, 70), rgb(255, 184, 208) } do
		local e = smoke(above(CFrame.new(o + at(if i == 1 then N else E, 34, 26)), 130, 70), "core_main.dds", c, c, 0.75, Quality.n(4), 9, 2, 0, 0)
		e.EmissionDirection, e.Acceleration, e.SpreadAngle = Enum.NormalId.Bottom, Vector3.new(0.5, -0.25, 0.3), Vector2.new(50, 50)
		leaves[i] = e
	end
	local rain = smoke(above(CFrame.new(o + Vector3.new(0, 34, 0)), 130, 130), "sparkles_main.dds", WHITE, rgb(190, 226, 255), 0.8, Quality.n(50), 0.9, 46, 0.4, 0.15)
	rain.EmissionDirection, rain.SpreadAngle, rain.Enabled = Enum.NormalId.Bottom, Vector2.new(3, 3), false
	local arc = above(facing(o, E, 200, -6), 1, 1)
	local bows = {}
	for k, c in { rgb(255, 96, 90), rgb(255, 186, 80), rgb(255, 240, 120), rgb(120, 220, 140), rgb(100, 170, 255) } do
		local a, b, w = Instance.new("Attachment"), Instance.new("Attachment"), 118 - k * 4
		a.CFrame, b.CFrame = CFrame.new(-w, 0, 0) * ang(0, 0, PI / 2), CFrame.new(w, 0, 0) * ang(0, 0, -PI / 2)
		a.Parent, b.Parent = arc, arc
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = a, b, true, 24
		beam.CurveSize0, beam.CurveSize1, beam.Width0, beam.Width1 = w * 0.86, w * 0.86, 4.2, 4.2
		beam.Color, beam.LightEmission, beam.LightInfluence, beam.Transparency, beam.Parent = ColorSequence.new(c), 0.3, 0, NumberSequence.new(1), arc
		bows[k] = beam
	end
	local seen, gust = 0, -1
	Life.move(o, 1000, function(t)
		local k = t % 38
		local wet = round == 2 and k > 5 and k < 17
		if rain.Enabled ~= wet then rain.Enabled = wet end
		local show = if round == 2 then smooth(11, 17, k) * (1 - smooth(27, 34, k)) else 0
		show = math.floor(show * 12) / 12
		if show ~= seen then seen = show; for _, b in bows do b.Transparency = NumberSequence.new(1 - show * 0.5) end end
		if t // 17 ~= gust then
			if gust >= 0 then for _, e in leaves do e:Emit(Quality.n(12)) end end
			gust = t // 17
		end
	end)
end
-- Fireworks once it is dark, and confetti in the four colours after a knockout or an ultimate.
local function party(f: Instance, o: Vector3)
	local rng = Random.new(5)
	local function host(): Part
		local p = part(f, Vector3.one, CFrame.new(o), WHITE, PLAIN)
		p.Transparency = 1
		return p
	end
	local shells, guns, nextOne = {}, {}, 0
	for i, c in { rgb(255, 206, 96), rgb(255, 110, 120), rgb(120, 220, 255), rgb(190, 150, 255) } do
		local h = host()
		local e = smoke(h, "sparkles_main.dds", WHITE:Lerp(c, 0.5), c, 5.5, 0, 2.2, 36, 1, 0)
		e.SpreadAngle, e.Drag, e.Acceleration, e.Speed = Vector2.new(180, 180), 2.3, Vector3.new(0, -9, 0), NumberRange.new(if i % 2 == 0 then 46 else 30, 50)
		local spark = part(f, Vector3.new(0.9, 5, 0.9), CFrame.new(o), rgb(255, 226, 160), M.Neon)
		spark.Transparency = 1
		shells[i] = { host = h, e = e, spark = spark }
	end
	for i, c in { RED, SUN, SKY, MINT } do
		local h = host()
		local e = smoke(h, "core_main.dds", c, c, 1.9, 0, 4.5, 40, 0, 0)
		e.SpreadAngle, e.Drag, e.Acceleration, e.Speed = Vector2.new(34, 34), 1.5, Vector3.new(0, -9, 0), NumberRange.new(22, 48)
		guns[i] = { host = h, e = e }
	end
	local function ahead(): number
		local look = workspace.CurrentCamera.CFrame.LookVector
		return math.atan2(look.Z, look.X)
	end
	local function fire(count: number)
		task.spawn(function()
			for _ = 1, count do
				nextOne = nextOne % #shells + 1
				local s = shells[nextOne]
				local high = o + at(ahead() + rng:NextNumber(-0.6, 0.6), rng:NextNumber(150, 180), rng:NextNumber(52, 72))
				task.spawn(function()
					s.spark.Transparency = 0
					for k = 1, 16 do
						if not s.spark.Parent then return end
						s.spark.CFrame = CFrame.new(high - Vector3.new(0, 46 * (1 - k / 16) ^ 2, 0))
						task.wait(1 / 24)
					end
					s.spark.Transparency = 1
					s.host.CFrame = CFrame.new(high)
					s.e:Emit(Quality.n(80))
				end)
				task.wait(rng:NextNumber(0.3, 0.6))
				if not f:IsDescendantOf(workspace) then return end
			end
		end)
	end
	local function confetti(count: number)
		for i, g in guns do
			g.host.CFrame = CFrame.new(o + at(ahead() + (i - 2.5) * 0.34, 64, 2))
			g.e:Emit(Quality.n(count))
		end
	end
	Life.on("ko", function() struck = now; confetti(26); fire(if round == 3 then 5 else 2) end)
	Life.on("ult", function() confetti(14) end)
	Life.on("end", function() struck = now; confetti(34); fire(12) end)
	local due = 0
	Life.move(o, 1000, function(t)
		if t < due then return end
		if round == 3 and due > 0 then fire(3) end
		due = t + rng:NextNumber(8, 14)
	end)
end

---------------------------------------------------------------- All of it
return function(o: Vector3, f: Instance): Vector3?
	Scene.light(HOURS[1])
	Life.begin()
	Life.hours(HOURS)
	table.clear(lit)
	now, struck, round = 0, -99, 1
	Life.on("round", function(info) round = math.clamp(info.round or 1, 1, 3) end)
	Life.move(o, 1000, function(t) now = t end)
	local rng = Random.new(8)
	Kit.paint(o, f, { from = 60, side = 112, depth = 18, height = height, top = top, water = function(_, z) return z > 60 end })
	Kit.rim(f, o, 62.5, PALE, PLAIN, function(a) return ({ RED, SUN, JADE, SKY })[a * 28 // TAU % 4 + 1]:Lerp(WHITE, 0.15) end)
	palace(f, o, rng); canal(f, o, rng); market(f, o, rng); valley(f, o, rng)
	-- The stand of the guests, on both sides of the palace stair
	local seats = {}
	for s = -1, 1, 2 do
		for row = 0, 2 do
			local r, y = 87 + row * 5.6, 1.8 + row * 2.6
			for k = 0, 3 do
				part(f, Vector3.new(r * 0.112, 5.4, 5.8), facing(o, W + s * (0.2 + k * 0.11), r, y - 2.7), PALE:Lerp(CREAM, (k + row) % 2), PLAIN)
				if row == 0 then part(f, Vector3.new(r * 0.1, 1.5, 0.2), facing(o, W + s * (0.2 + k * 0.11), r - 2.95, y - 0.95), if k % 2 == 0 then RED else JADE, PLAIN) end
			end
			for k = 0, 3 do table.insert(seats, facing(o, W + s * (0.18 + k * 0.108 + row % 2 * 0.03) + rng:NextNumber(-0.012, 0.012), r, y)) end
		end
		People.drum(f, facing(o, W + s * 0.68, 86, 0.6), 7)
		for k = 0, 2 do banner(f, facing(o, W + s * (0.13 + k * 0.2), 81, 0), if k % 2 == 0 then RED else JADE, k * s) end
	end
	-- Onlookers before the market and along the canal
	for k = -3, 3 do table.insert(seats, facing(o, N + k * 0.15 + rng:NextNumber(-0.03, 0.03), 86 + k % 2 * 2, 0.6)) end
	for k = -2, 2 do table.insert(seats, facing(o, S + k * 0.2 + rng:NextNumber(-0.03, 0.03), 87 + k % 2 * 2, 0.6)) end
	People.crowd(f, seats, rng, GAY)
	for _, mid in { S, N } do
		for _, a in { mid - 0.62, mid + 0.26 } do -- the middle stays open: the bridge, the street
			for k = 0, 1 do box(f, CFrame.new(o + at(a + k * 0.36, 82)), 0.7, 17, 0.7, 0, 8, 0, RED) end
			pennants(f, o + at(a, 82, 16.4), o + at(a + 0.36, 82, 16.4), 7)
		end
	end
	-- Trees between the four views: cherry on the valley's side, ginkgo on the palace's
	for _, a in { 0.92, 1.0, 2.3, 2.42, -2.42, -2.3, -0.98, -0.88 } do
		Kit.tree(f, o + at(a, rng:NextNumber(86, 96), 0.6), rng:NextNumber(12, 15), if math.abs(a) < 1.5 then PINK else rgb(250, 194, 56), rng)
	end
	-- Low flower tubs with a lamp stand round the ring
	for i = 0, 11 do
		local cf = facing(o, i * TAU / 12 + 0.13, 67, 0.6)
		part(f, Vector3.new(1.5, 2.8, 2.8), cf * CFrame.new(0, 0.7, 0) * ang(0, 0, PI / 2), rgb(206, 98, 58), PLAIN, TUBE)
		part(f, Vector3.new(3, 1.9, 3), cf * CFrame.new(0, 1.8, 0), if i % 2 == 0 then PINK else SUN, PLAIN, BALL)
	end
	clouds(f, o); pigeons(f, o, rng); weather(f, o); party(f, o)
	Life.on("round", function()
		for _, l in lit do
			local on = round >= l.from
			l.p.Material, l.p.Color = if on then M.Neon else PLAIN, if on then l.night else l.day
		end
	end)
	return o + at(S + 0.48, 112, 8)
end
