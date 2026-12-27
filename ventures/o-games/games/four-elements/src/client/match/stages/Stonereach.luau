--!strict
-- Stonereach Quarry: a mountain is being carved into guardians of stone. The ring is the floor of the pit.
--   east   the great guardian on its throne, still without its right hand, which hangs from a crane
--   north  the terraces: the great crane with its treadwheel, ore carts on rails, workers, a drum
--   west   the canyon opens on a wide green land: mesas, an arch, a river, a caravan of horned beasts
--   south  a temple carved out of the cliff, a great gong before it, water falling on both sides
-- Round 1 is a clear warm day, in round 2 a dust storm rolls through, round 3 is a violet sunset in which the
-- veins of jade glow. At a knockout the gong swings, the guardian opens its eyes and rocks come down the cliffs.
local Kit = require(script.Parent.Kit)
local Life = require(script.Parent.Life)
local People = require(script.Parent.People)
local Quality = require(script.Parent.Parent.Parent.fx.Quality)
local Scene, part, smoke, at, facing, smooth, rgb = Kit.Scene, Kit.part, Kit.smoke, Kit.at, Kit.facing, Kit.smooth, Kit.rgb
local M, BALL, TUBE, WHITE, BLACK, GOLD, WOOD, TAU = Kit.M, Kit.BALL, Kit.TUBE, Kit.WHITE, Kit.BLACK, Kit.GOLD, Kit.WOOD, Kit.TAU
local ang, new = CFrame.Angles, CFrame.new
local PALE, SHADE, OCHRE, CLAY, CREAM = rgb(232, 221, 198), rgb(186, 172, 150), rgb(234, 178, 104), rgb(216, 118, 78), rgb(242, 214, 168)
local TEAL, RED, SAFFRON, PLANK, DARK = rgb(34, 140, 140), rgb(206, 62, 48), rgb(244, 172, 58), rgb(186, 138, 90), rgb(54, 40, 38)
local JADE, GLOW, WAKE = rgb(84, 148, 112), rgb(64, 214, 112), rgb(186, 255, 206)
local LAMP = rgb(255, 196, 104)
-- Warm day, dust storm, sunset. The fighters keep a bright, even light throughout.
local HOURS: { Scene.Light } = {
	{ clock = 14.6, bright = 2.3, expose = 0, ambient = rgb(142, 132, 124), outdoor = rgb(160, 152, 146), air = rgb(214, 222, 226), decay = rgb(222, 178, 130), haze = 1.2, density = 0.24, glare = 0.2, tint = rgb(255, 249, 236), sat = 0.12, contrast = 0.1 },
	{ clock = 15.5, bright = 1.9, expose = 0.08, ambient = rgb(142, 122, 100), outdoor = rgb(162, 138, 108), air = rgb(232, 184, 120), decay = rgb(190, 124, 70), haze = 2.6, density = 0.42, glare = 0.2, tint = rgb(255, 242, 220), sat = 0.06, contrast = 0.1 },
	{ clock = 17.56, bright = 2, expose = 0.16, ambient = rgb(144, 120, 136), outdoor = rgb(160, 136, 156), air = rgb(236, 124, 116), decay = rgb(118, 56, 132), haze = 1.8, density = 0.28, glare = 0.5, tint = rgb(255, 240, 240), sat = 0.14, contrast = 0.12 },
}
local asleep = rgb(60, 104, 82) -- the guardian's eyes while nothing happens
local wind = 0.3 -- how hard it blows: every cloth listens to it
local jade: { { p: Part, eye: boolean? } } = {}
local lamps: { Part } = {}

---------------------------------------------------------------- Land
local SEG = TAU / 16 -- the pit has sixteen straight sides; side 0 looks east
local STEP, TOP = { 84, 104, 126, 150 }, { 7.5, 17, 30, 44 } -- where each terrace begins, and how high it lies
local OPEN = math.pi - SEG * 1.5 -- from this angle on the canyon is open
local MESAS = { { -196, 52, 20, 38 }, { -204, -18, 13, 26 }, { -168, -96, 18, 40 }, { -150, 118, 17, 34 } }
-- Distance to the middle of the side in this direction, and which side that is.
local function flat(x: number, z: number, r: number): (number, number)
	local a = math.atan2(z, x); local k = math.floor(a / SEG + 0.5)
	return r * math.cos(a - k * SEG), k
end
local function river(z: number): number return -166 + math.sin(z * 0.035) * 12 end
local function height(x: number, z: number, r: number): number
	local n = math.noise(x * 0.03, z * 0.03, 7)
	if math.abs(math.atan2(z, x)) > OPEN then
		local h = 0.4 + n * 2 * smooth(84, 110, r) + smooth(6, 13, math.abs(x - river(z))) * 8 - 8
		for _, m in MESAS do local d = math.sqrt((x - m[1]) ^ 2 + (z - m[2]) ^ 2) + n * 7; h = math.max(h, (1 - smooth(m[3], m[3] + 4, d)) * m[4], (1 - smooth(m[3] + 4, m[3] + 14, d)) * m[4] * 0.35) end
		return h
	end
	if x > 0 and math.abs(z) < 58 then -- the guardian's niche, and the mountain behind it
		return if x < 186 then 0.4 else 44 + smooth(230, 184, math.sqrt((x - 212) ^ 2 + z * z) + 180) * 34 + n * 12
	end
	if z > 0 and math.abs(x) < 46 then return if z < 134 then 1.4 else 50 + n * 8 end
	local q = flat(x, z, r); local h = 0
	for i, s in STEP do if q > s then h = TOP[i] end end
	return if q > 170 then h + smooth(170, 182, q) * (7 + n * 16) else h
end
local function top(x: number, z: number, h: number): Enum.Material
	local n = math.noise(x * 0.05, z * 0.05, 2)
	if math.abs(math.atan2(z, x)) > OPEN then return if h > 5 then M.Sandstone elseif h < -1 or n > 0.28 then M.Sand else M.Grass end
	if h > 43 and (if z > 0 and math.abs(x) < 46 then z > 148 elseif x > 0 and math.abs(z) < 60 then x > 200 else flat(x, z, math.sqrt(x * x + z * z)) > 162 + n * 14) then return M.Grass end
	return if n > 0.05 then M.Sand else M.Sandstone
end
local function unseen(f: Instance, size: Vector3, cf: CFrame): Part
	local p = part(f, size, cf, BLACK, M.SmoothPlastic); p.Transparency = 1
	return p
end
-- Plain blocks standing in one frame: { width, height, depth, x, y, z, colour, lean?, turn? }
local function build(f: Instance, cf: CFrame, list: { { any } })
	for _, b in list do part(f, Vector3.new(b[1], b[2], b[3]), cf * new(b[4], b[5], b[6]) * ang(0, b[9] or 0, b[8] or 0), b[7], M.SmoothPlastic) end
end
local function vein(f: Instance, size: Vector3, cf: CFrame, eye: boolean?): Part
	local p = part(f, size, cf, JADE, M.Neon); table.insert(jade, { p = p, eye = eye })
	return p
end
local function lamp(f: Instance, cf: CFrame)
	part(f, Vector3.new(0.5, 6, 0.5), cf * new(0, 3, 0), WOOD, M.SmoothPlastic); table.insert(lamps, part(f, Vector3.new(1.5, 1.9, 1.5), cf * new(0, 6.4, 0), rgb(226, 190, 140), M.Neon))
end
-- The cut faces of the terraces: big blocks in bands of colour, here and there a vein of jade.
local function faces(f: Instance, o: Vector3, rng: Random)
	local bands = { { OCHRE, CLAY }, { CREAM, OCHRE }, { CLAY, CREAM }, { CREAM, CLAY } }
	for k = -6, 6 do
		if math.abs(k) < 2 or k == 4 then continue end
		for i, r in STEP do
			local low, high = if i == 1 then -1 else TOP[i - 1], TOP[i]; local w = 2 * r * math.tan(SEG / 2); local n = 3
			for j = 1, n do
				local x = (j - (n + 1) / 2) * w / n; local cf = facing(o, k * SEG, r - 1.8 - rng:NextNumber(0, 1.6)) * new(x, 0, 0); local p = cf.Position - o
				if (p.Z > 0 and math.abs(p.X) < 48) or (p.X > 0 and math.abs(p.Z) < 58) then continue end
				local cut = low + (high - low) * rng:NextNumber(0.58, 0.72)
				part(f, Vector3.new(w / n + 1, cut - low, 5), cf * new(0, (cut + low) / 2, 1), bands[i][1]:Lerp(WHITE, rng:NextNumber(0, 0.16)), M.SmoothPlastic)
				part(f, Vector3.new(w / n + 1, high - cut, 5), cf * new(0, (cut + high) / 2 + 0.25, 1.7), bands[i][2]:Lerp(WHITE, rng:NextNumber(0, 0.16)), M.SmoothPlastic)
				if rng:NextNumber() < 0.42 then
					local s = rng:NextNumber(-0.5, 0.5); local mid = cf * new(rng:NextNumber(-w, w) * 0.08, (low + cut) / 2, -1.55); local len = (cut - low) * 0.5
					vein(f, Vector3.new(1.1, len, 0.3), mid * ang(0, 0, s) * new(0, len * 0.45, 0)); vein(f, Vector3.new(0.8, len * 1.3, 0.3), mid * ang(0, 0, s + 0.8) * new(0, -len * 0.55, 0))
				end
			end
		end
	end
	-- The walls of the guardian's niche, and the two ends of the pit where the canyon opens
	local function wall(cf: CFrame, h: number, i: number)
		part(f, Vector3.new(9, h * 0.62, 15.4), cf * new(rng:NextNumber(-1, 1), h * 0.31 - 1, 0), if i % 2 == 0 then OCHRE else CREAM, M.SmoothPlastic)
		part(f, Vector3.new(9, h * 0.4, 15.4), cf * new(rng:NextNumber(-1, 1), h * 0.8 - 1, 0), CLAY:Lerp(WHITE, i % 2 * 0.14), M.SmoothPlastic)
	end
	for s = -1, 1, 2 do
		for i = 0, 5 do
			wall(new(o + Vector3.new(97 + i * 15, 0, s * 59)) * ang(0, math.pi / 2, 0), 13 + math.min(i, 3) * 11 + rng:NextNumber(0, 4), i)
			wall(facing(o, s * (OPEN + 0.01), 91 + i * 15), ({ 8, 18, 27, 32, 45, 48 })[i + 1] + rng:NextNumber(0, 3), i + 1)
		end
	end
	-- Dark pines along the top
	for i = 1, 26 do
		local a = -2.5 + i / 26 * 5; local r = 178 + i * 7 % 3 * 9; local p = at(a, r); local h = rng:NextNumber(9, 15); local foot = o + Vector3.new(p.X, height(p.X, p.Z, r) - 0.5, p.Z)
		part(f, Vector3.new(1.4, h, 1.4), new(foot + Vector3.new(0, h / 2, 0)), WOOD, M.SmoothPlastic)
		for k = 0, 2 do part(f, Vector3.new(8.5 - k * 2.4, 1.7, 8.5 - k * 2.4), new(foot + Vector3.new(k % 2 * 1.2, h * (0.5 + k * 0.25), 0)) * ang(0, k + i, 0), rgb(58, 116, 84):Lerp(rgb(112, 156, 78), rng:NextNumber(0, 0.6)), M.SmoothPlastic) end
	end
end

---------------------------------------------------------------- People at work
-- A mason who swings a hammer, and throws it up when a blow lands well.
local function mason(f: Instance, cf: CFrame, i: number)
	local c = People.CLOTH[i % #People.CLOTH + 1]
	build(f, cf, { { 2, 3.4, 1.2, 0, 1.7, 0, c }, { 1.2, 1.2, 1.2, 0, 4, 0, rgb(200, 146, 104) }, { 2.6, 0.5, 2.6, 0, 4.8, 0, rgb(230, 198, 126) }, { 0.7, 2, 0.7, -1.3, 2.2, 0, c } })
	local arm, shaft, head = part(f, Vector3.new(0.75, 2.2, 0.75), cf, rgb(200, 146, 104), M.SmoothPlastic), part(f, Vector3.new(0.4, 3, 0.4), cf, WOOD, M.SmoothPlastic), part(f, Vector3.new(1.9, 1.1, 1.1), cf, DARK, M.SmoothPlastic)
	Life.move(cf.Position, 6, function(t, put)
		local u = (t * 0.8 + i * 0.37) % 1; local lift = if Life.cheer > 0.3 then 2.9 + math.sin(t * 12 + i) * 0.2 elseif u < 0.16 then 2.8 - u / 0.16 * 1.7 else 1.1 + (u - 0.16) / 0.84 * 1.7
		local a = cf * new(1.35, 3, 0) * ang(lift, 0, 0) * new(0, -1, 0); put(arm, a); put(shaft, a * new(0, -1.4, -0.9) * ang(-1, 0, 0)); put(head, a * new(0, -2.2, -2.2) * ang(-1, 0, 0))
	end)
end
-- A scaffold: floors, poles, a ladder, and a mason on some floors.
local function scaffold(f: Instance, cf: CFrame, w: number, floors: number, d: number, seed: number)
	local h = floors * 8
	for k = 1, floors do
		part(f, Vector3.new(w, 0.6, d), cf * new(0, k * 8, 0), PLANK, M.SmoothPlastic); part(f, Vector3.new(w, 0.35, 0.35), cf * new(0, k * 8 + 2.6, -d / 2), WOOD, M.SmoothPlastic)
		if (k + seed) % 2 == 0 then mason(f, cf * new((k % 3 - 1) * w * 0.28, k * 8 + 0.3, 0) * ang(0, math.pi * 0.75, 0), k + seed) end
	end
	for x = -1, 1, 2 do for z = -1, 1, 2 do part(f, Vector3.new(0.7, h + 5, 0.7), cf * new(x * w / 2, h / 2 + 2, z * d / 2), WOOD, M.SmoothPlastic) end end
	part(f, Vector3.new(0.5, h * 1.04, 0.5), cf * new(0, h / 2, -d / 2) * ang(0, 0, math.atan(w / h) * 0.9), WOOD, M.SmoothPlastic)
end
-- A crane: its boom rises and sinks slowly, `load` hangs from it (blocks as in `build`), a man walks its wheel.
local function crane(f: Instance, cf: CFrame, high: number, long: number, rope: number, wheel: number, load: { { any } }, late: number, face: number?)
	for s = -1, 1, 2 do
		part(f, Vector3.new(1.8, high * 1.04, 1.8), cf * new(s * high * 0.13, high / 2, 0) * ang(0, 0, s * 0.25), WOOD, M.SmoothPlastic)
		part(f, Vector3.new(1.4, high * 1.05, 1.4), cf * new(0, high / 2, high * 0.16) * ang(0.3, 0, 0) * new(s, 0, 0), WOOD, M.SmoothPlastic)
	end
	part(f, Vector3.new(high * 0.32, 1.2, 1.2), cf * new(0, high * 0.4, 0), WOOD, M.SmoothPlastic); part(f, Vector3.new(4, 3, 4), cf * new(0, high, 0), DARK, M.SmoothPlastic)
	local boom, stay, line = part(f, Vector3.new(1.8, 1.8, long * 1.25), cf, PLANK, M.SmoothPlastic), part(f, Vector3.new(5, 5, 6), cf, SHADE, M.SmoothPlastic), part(f, Vector3.new(0.5, rope, 0.5), cf, rgb(110, 84, 58), M.SmoothPlastic)
	local hung = {}; for i, b in load do hung[i] = { p = part(f, Vector3.new(b[1], b[2], b[3]), cf, b[7], M.SmoothPlastic), cf = new(b[4], b[5], b[6]) * ang(0, b[9] or 0, b[8] or 0) } end
	local rim, spokes = {}, {}; local hub = cf * new(0, wheel + 0.6, -3.4)
	for k = 1, 12 do rim[k] = part(f, Vector3.new(wheel * 0.54, 0.9, 4), cf, if k % 2 == 0 then PLANK else WOOD, M.SmoothPlastic) end
	for k = 1, 3 do spokes[k] = part(f, Vector3.new(wheel * 2, 0.8, 0.8), cf, WOOD, M.SmoothPlastic) end
	part(f, Vector3.new(6, 2.6, 2.6), hub * ang(0, math.pi / 2, 0), GOLD, M.SmoothPlastic, TUBE); local legs = {}
	local man = hub * new(wheel * 0.2, -wheel + 0.7, -0.6) * ang(0, -math.pi / 2, 0)
	build(f, man, { { 2, 2.2, 1.2, 0, 3, 0, TEAL }, { 1.2, 1.2, 1.2, 0, 4.7, 0, rgb(200, 146, 104) }, { 2.4, 0.5, 2.4, 0, 5.4, 0, rgb(230, 198, 126) } })
	for s = 1, 2 do legs[s] = part(f, Vector3.new(0.9, 2, 0.9), man, DARK, M.SmoothPlastic) end; local reach = high + long * 0.5
	Life.move((cf * new(0, high / 2, -long / 2)).Position, reach, function(t, put)
		local rise = math.sin(t * 0.16 + late); local arm = cf * new(0, high + 1, 0) * ang(0.42 + rise * 0.2, math.sin(t * 0.11 + late) * 0.12, 0)
		put(boom, arm * new(0, 0, -long * 0.375)); put(stay, arm * new(0, -1, long * 0.24)); local tip = (arm * new(0, 0, -long)).Position
		local swing = new(tip) * cf.Rotation * ang(math.sin(t * 0.8 + late) * (0.02 + wind * 0.05 + Life.shake * 0.06), 0, math.cos(t * 0.7 + late) * (0.02 + wind * 0.05))
		put(line, swing * new(0, -rope / 2, 0)); local hook = swing * new(0, -rope, 0) * ang(0, (face or 0) + math.sin(t * 0.21 + late) * 0.3, 0)
		for _, h in hung do put(h.p, hook * h.cf) end
		local turn = math.cos(t * 0.16 + late) * 1.2 + t * 0.35
		for k, p in rim do put(p, hub * ang(0, 0, turn + k * TAU / 12) * new(0, wheel, 0)) end
		for k, p in spokes do put(p, hub * ang(0, 0, turn + k * math.pi / 3)) end
		for s, p in legs do put(p, man * new(if s == 1 then -0.5 else 0.5, 2, 0) * ang(math.sin(t * 4 + s * math.pi) * 0.6, 0, 0) * new(0, -1, 0)) end
	end)
end

---------------------------------------------------------------- East: the guardian
local function guardian(f: Instance, o: Vector3)
	local g = facing(o, 0, 162, 0)
	build(f, g, {
		{ 74, 4, 46, 0, 1.6, 0, SHADE }, { 66, 3, 40, 0, 5, 0, PALE }, { 46, 18, 20, 0, 15, 12, SHADE }, { 52, 40, 6, 0, 24, 20, OCHRE:Lerp(SHADE, 0.4) }, -- the steps and the throne
		{ 11, 17, 11, 13, 14, -12, PALE }, { 11, 17, 11, -13, 14, -12, PALE }, { 13, 4, 17, 13, 8, -15, SHADE }, { 13, 4, 17, -13, 8, -15, SHADE }, -- shins and feet
		{ 13, 9, 28, 13, 24, -3, PALE }, { 13, 9, 28, -13, 24, -3, PALE }, { 12, 3, 12.6, 13, 20, -12.4, SHADE }, { 12, 3, 12.6, -13, 20, -12.4, SHADE },
		{ 13, 16, 2, 0, 20, -11, SHADE }, { 9, 14, 1, 0, 19.5, -12.2, PALE }, -- the apron between the knees
		{ 28, 9, 16, 0, 30, 6, SHADE }, { 33, 15, 18, 0, 39.5, 6, PALE }, { 34, 2.6, 19, 0, 31, 5.6, rgb(168, 150, 124) }, { 23, 11, 1.4, 0, 39, -3, OCHRE:Lerp(SHADE, 0.5) },
		{ 10, 5, 9, 0, 48, 5, SHADE }, { 16, 15, 14, 0, 55, 3, PALE }, { 14, 4.4, 1, 0, 56.4, -4.2, rgb(112, 98, 88) }, -- neck, head, the hollows of the eyes
		{ 8, 2.4, 3.4, 4.4, 59.4, -4.6, SHADE, 0.2 }, { 8, 2.4, 3.4, -4.4, 59.4, -4.6, SHADE, -0.2 }, { 3, 7, 3.6, 0, 55.4, -5, PALE }, { 5, 1.2, 1, 0, 49.6, -4.4, rgb(112, 98, 88) }, -- brows, nose, mouth
		{ 7.4, 1.7, 2, 4, 51.2, -5, SHADE, -0.32 }, { 7.4, 1.7, 2, -4, 51.2, -5, SHADE, 0.32 }, { 9, 5, 3, 0, 46.6, -4.8, SHADE }, { 6, 4, 3, 0, 42.8, -6, PALE }, { 3, 3.4, 2.6, 0, 39.4, -6.4, SHADE }, -- moustache and beard
		{ 20, 3.4, 18, 0, 62.4, 3, SHADE }, { 14, 4, 13, 0, 65.6, 3, PALE }, { 4, 5, 4, 0, 69.6, 3, GOLD }, { 5, 3.4, 1, 0, 62.4, -6.4, GOLD }, { 2.8, 14, 12, 9.6, 55, 4, SHADE, 0.14 }, { 2.8, 14, 12, -9.6, 55, 4, SHADE, -0.14 }, -- the helmet
		-- The finished arm rests on the knee and holds the hammer of the first mason
		{ 15, 4, 17, 21, 46, 5, SHADE, -0.24 }, { 13, 4, 15, 23, 42.6, 5, PALE, -0.24 }, { 11, 4, 13, 24, 39.4, 5, SHADE, -0.2 }, { 8, 15, 9, 22.6, 33, 4, PALE, 0.06 }, { 8, 8, 21, 21.6, 29, -8, PALE }, { 9.4, 7, 8, 21.6, 30, -20, SHADE },
		{ 3, 34, 3, 21.6, 22, -20, rgb(150, 120, 92) }, { 18, 9, 9, 21.6, 10.6, -20, rgb(150, 138, 126) }, { 20, 2, 10, 21.6, 10.6, -20, GOLD },
		-- The other shoulder is still raw rock
		{ 13, 9, 15, -21, 44, 5, OCHRE, 0.1, 0.2 }, { 10, 12, 11, -23, 35, 4, CLAY, -0.12, -0.2 }, { 8, 7, 8, -20, 49, 7, CLAY, 0.4, 0.4 }, { 9, 6, 9, -24, 27.5, 3, OCHRE, 0.2, 0.5 },
	})
	-- A disc of stone behind the head, set with jade; a jewel on the chest; the eyes
	for _, d in { { 46, 3, 14, SHADE }, { 38, 3, 13.4, CLAY }, { 30, 3, 12.8, PALE } } do part(f, Vector3.new(d[2] :: number, d[1] :: number, d[1] :: number), g * new(0, 52, d[3] :: number) * ang(0, math.pi / 2, 0), d[4] :: Color3, M.SmoothPlastic, TUBE) end
	for k = 0, 11 do vein(f, Vector3.new(2.6, 2.6, 0.8), g * new(0, 52, 11.8) * ang(0, 0, k * TAU / 12) * new(0, 17, 0) * ang(0, 0, math.pi / 4)) end
	vein(f, Vector3.new(1, 6, 6), g * new(0, 33.4, -3.4) * ang(0, math.pi / 2, 0)).Shape = TUBE
	for k = -3, 3 do vein(f, Vector3.new(3, 1.4, 0.5), g * new(k * 8.6, 5, -20.1)) end; local glare = {}
	for s = -1, 1, 2 do
		local p = vein(f, Vector3.new(4.6, 2, 0.8), g * new(s * 4.1, 56.2, -4.7) * ang(0, 0, s * 0.16), true); local e = smoke(p, "core_main.dds", GLOW, GLOW, 15, 0, 2.6, 0, 1, 0.45)
		glare[#glare + 1] = e
	end
	local turn = 0
	local function wake(long: number)
		turn += 1
		local mine = turn
		for _, e in glare do e:Emit(2) end
		for _, j in jade do if j.eye then j.p.Color = WAKE end end
		task.delay(long, function() if turn ~= mine or not f:IsDescendantOf(workspace) then return end; for _, j in jade do if j.eye then j.p.Color = asleep end end end)
	end
	Life.on("ko", function() wake(5) end); Life.on("ult", function() wake(4) end); Life.on("end", function() wake(30) end)
	-- The hand that is still missing hangs from the crane beside it
	local hand = { { 17, 13, 6, 0, -14, 0, PALE }, { 5, 11, 5.4, 10, -13, -0.6, PALE, -0.7 }, { 12, 6, 5.4, 0, -23, 0, SHADE }, { 18, 1, 7, 0, -11, 0, RED } } :: { { any } }
	for k = 0, 3 do table.insert(hand, { 3.7, 11 - math.abs(k - 1.5) * 1.3, 5.2, (k - 1.5) * 4.3, -3, -0.4, if k % 2 == 0 then PALE else SHADE }) end
	crane(f, g * new(-50, 0, -14) * ang(0, -1.3, 0), 34, 24, 12, 8.5, hand, 0, 1.3)
	scaffold(f, g * new(-32, 3, 5), 13, 6, 9, 0); scaffold(f, g * new(35, 2, 4), 11, 4, 8, 1)
	part(f, Vector3.new(15, 0.6, 6), g * new(-17, 52, -3), PLANK, M.SmoothPlastic); mason(f, g * new(-13, 52.3, -3) * ang(0, -math.pi / 2, 0), 2)
	-- Chips and dust where they work
	smoke(unseen(f, Vector3.new(10, 14, 4), g * new(-22, 40, -4)), "smoke_main.dds", CREAM, OCHRE, 7, 1.4, 3, 2, 0, 0.6).Acceleration = Vector3.new(0, -1.5, 0)
end

---------------------------------------------------------------- North: rails and carts
-- A place on the track at this angle: the track is as straight as the sides of the pit.
local function track(o: Vector3, a: number, r: number, y: number): CFrame
	local k = math.floor(a / SEG + 0.5); local d = (a - k * SEG) / SEG; local p = o + at(a, r / math.cos(a - k * SEG), y)
	return new(p) * ang(0, math.pi / 2 - (k + (smooth(0.4, 0.6, d) - smooth(0.4, 0.6, -d)) * 0.5) * SEG - math.pi, 0)
end
local function rails(f: Instance, o: Vector3, r: number, y: number, way: number, count: number)
	local from, to = -5.9 * SEG, -2.1 * SEG
	for k = -6, -2 do
		local cf = facing(o, k * SEG, r, y); local w = 2 * r * math.tan(SEG / 2)
		for s = -1, 1, 2 do part(f, Vector3.new(w + 0.6, 0.5, 0.5), cf * new(0, 0.7, s * 1.4), rgb(112, 96, 92), M.SmoothPlastic) end
		for j = 0, 5 do part(f, Vector3.new(1, 0.4, 4.4), cf * new((j - 2.5) * w / 6, 0.35, 0), WOOD, M.SmoothPlastic) end
	end
	-- The carts come out of one tunnel and go into the other
	for i, a in { from, to } do
		local cf = track(o, a, r, y) * new(if i == 1 then -3 else 3, 0, 0); part(f, Vector3.new(7, 9, 7), cf * new(0, 4, 0), rgb(46, 34, 36), M.SmoothPlastic)
		for s = -1, 1, 2 do part(f, Vector3.new(8, 10, 1.4), cf * new(0, 4.6, s * 4), WOOD, M.SmoothPlastic) end
		part(f, Vector3.new(9, 1.8, 10.4), cf * new(0, 9.6, 0), PLANK, M.SmoothPlastic)
	end
	local carts = {}
	for i = 1, count do
		local cargo = if i % 3 == 0 then JADE:Lerp(WHITE, 0.15) elseif i % 3 == 1 then CREAM else CLAY
		carts[i] = {
			box = part(f, Vector3.new(6.4, 2.6, 4), new(o), if i % 2 == 0 then RED else TEAL, M.SmoothPlastic), ore = part(f, Vector3.new(4.8, 2.6, 3), new(o), cargo, M.SmoothPlastic),
			a = part(f, Vector3.new(4.4, 1.6, 1.6), new(o), DARK, M.SmoothPlastic, TUBE), b = part(f, Vector3.new(4.4, 1.6, 1.6), new(o), DARK, M.SmoothPlastic, TUBE),
		}
	end
	Life.move(o + at(-math.pi / 2, r * 0.8, y), r, function(t, put)
		for i, c in carts do
			local k = (t * 0.021 * 100 / r + (i - 1) // 2 * 0.5 + i % 2 * 0.075) % 1
			if way < 0 then k = 1 - k end
			local cf = track(o, from + (to - from) * k, r, y) * new(0, math.abs(math.sin(t * 5 + i)) * 0.12, 0); put(c.box, cf * new(0, 2.9, 0)); put(c.ore, cf * new(0, 4.6, 0) * ang(0, i, 0.3))
			for s, w in { c.a, c.b } do put(w, cf * new(s * 4 - 6, 1.6, 0) * ang(0, math.pi / 2, 0) * ang(t * 6 * way, 0, 0)) end
		end
	end)
end

---------------------------------------------------------------- West: the wide land
local function beyond(f: Instance, o: Vector3)
	local land = part(f, Vector3.new(700, 2, 1500), new(o + Vector3.new(-540, -1.4, 0)), rgb(146, 164, 92), M.SmoothPlastic); land.CastShadow = false
	for i, m in { { -300, 60, 70, 62 }, { -340, -190, 90, 78 }, { -430, 30, 60, 84 }, { -470, 170, 150, 80 }, { -520, -230, 170, 104 }, { -300, 210, 60, 46 }, { -290, -104, 26, 46 } } do
		local cf = new(o + Vector3.new(m[1], 0, m[2])) * ang(0, i * 0.7, 0)
		build(f, cf, { { m[3] * 1.25, m[4] * 0.36, m[3], 0, m[4] * 0.16, 0, CLAY }, { m[3], m[4] * 0.5, m[3] * 0.8, 0, m[4] * 0.5, 0, OCHRE }, { m[3] * 0.96, m[4] * 0.2, m[3] * 0.76, 0, m[4] * 0.84, 0, CLAY:Lerp(CREAM, 0.3) } })
	end
	-- The arch the caravans steer by
	local g = facing(o, math.pi + 0.3, 184, 0)
	build(f, g, {
		{ 15, 30, 13, 19, 13, 0, CLAY, -0.1 }, { 13, 20, 12, 15.5, 33, 0, OCHRE, 0.3 }, { 18, 26, 14, -20, 11, 0, CLAY, 0.08 }, { 15, 20, 12, -17, 31, 0, OCHRE, -0.34 },
		{ 40, 9, 12, 0, 44, 0, CLAY:Lerp(CREAM, 0.35), 0.05 }, { 26, 5, 10, 3, 50, 0, OCHRE, 0.05 }, { 10, 7, 9, 28, 2, -6, OCHRE, 0.3, 0.5 },
	})
end
-- Great horned beasts carry stone and tents through the land.
local function caravan(f: Instance, o: Vector3)
	for i = 1, 4 do
		local fur = rgb(206, 140, 92):Lerp(rgb(150, 104, 86), i % 3 / 2); local cloth = ({ RED, TEAL, SAFFRON, rgb(150, 76, 140) })[i]; local list = {}
		local function put1(x: number, y: number, z: number, cf: CFrame, c: Color3) table.insert(list, { p = part(f, Vector3.new(x, y, z), new(o), c, M.SmoothPlastic), cf = cf }) end
		put1(8, 8, 15, new(0, 10, 0), fur); put1(7, 4, 7, new(0, 14.4, -4), fur:Lerp(BLACK, 0.15)); put1(8.6, 5, 10, new(0, 11.8, 1.6), cloth)
		if i % 2 == 0 then put1(6, 5.4, 7, new(0, 16.8, 2.4), CREAM) else put1(6, 4.6, 6.6, new(0, 16.4, 2.4), cloth:Lerp(WHITE, 0.5)); put1(9, 1.2, 10, new(0, 19.4, 2.4), cloth); put1(4.4, 1.6, 5, new(0, 20.6, 2.4), GOLD) end
		local head = {}
		local function put2(x: number, y: number, z: number, cf: CFrame, c: Color3) table.insert(head, { p = part(f, Vector3.new(x, y, z), new(o), c, M.SmoothPlastic), cf = cf }) end
		put2(5, 5.4, 6, new(0, 0, -2.6), fur:Lerp(BLACK, 0.2)); put2(3.6, 3, 3, new(0, -1.4, -6), fur:Lerp(WHITE, 0.25))
		for s = -1, 1, 2 do put2(5.4, 1.6, 1.6, new(s * 4.6, 2.2, -2.4) * ang(0, 0, s * 0.2), CREAM); put2(1.3, 5, 1.3, new(s * 7.6, 4.6, -3) * ang(-0.25, 0, s * 0.18), WHITE) end
		local legs = {}; for k = 1, 4 do legs[k] = part(f, Vector3.new(2.5, 7, 2.5), new(o), fur:Lerp(BLACK, 0.25), M.SmoothPlastic) end
		Life.move(o + Vector3.new(-124, 8, 0), 110, function(t, put)
			local z = 125 - (t * 3.4 + i * 29) % 250; local x = -122 - math.sin(z * 0.02) * 6
			local cf = new(o + Vector3.new(x, 0.3 + math.abs(math.sin(t * 1.5 + i)) * 0.35, z)) * ang(0, 0, math.sin(t * 1.5 + i) * 0.03)
			for _, b in list do put(b.p, cf * b.cf) end
			local neck = cf * new(0, 11, -8) * ang(math.sin(t * 0.75 + i) * 0.1 - 0.05 + Life.cheer * 0.35, 0, 0)
			for _, b in head do put(b.p, neck * b.cf) end
			for k, p in legs do put(p, cf * new(if k % 2 == 0 then 2.6 else -2.6, 7, if k > 2 then 5 else -5) * ang(math.sin(t * 1.5 + i + (if k == 1 or k == 4 then 0 else math.pi)) * 0.36, 0, 0) * new(0, -3.4, 0)) end
		end)
	end
end

---------------------------------------------------------------- South: the temple and the gong
local function eaves(f: Instance, cf: CFrame, w: number, d: number, c: Color3)
	build(f, cf, { { w, 1.4, d, 0, 0.7, 0, c }, { w * 0.88, 2.4, d * 0.8, 0, 2.4, 0, c:Lerp(WHITE, 0.12) }, { w * 0.74, 1.6, d * 0.6, 0, 4.2, 0, c }, { w * 0.12, 1.2, d, w * 0.53, 1.7, 0, GOLD, 0.36 }, { w * 0.12, 1.2, d, w * -0.53, 1.7, 0, GOLD, -0.36 } })
end
local function temple(f: Instance, o: Vector3)
	local g = facing(o, math.pi / 2, 126, 1.4); local roof = rgb(52, 128, 120)
	for k = 0, 4 do part(f, Vector3.new(58 - k * 2, 1.5, 22 - k * 3), g * new(0, k * 1.4 + 0.4, 2 + k), if k % 2 == 0 then CREAM else PALE, M.SmoothPlastic) end
	build(f, g, { { 58, 34, 4, 0, 20, 9, CLAY }, { 10, 20, 1, 0, 16, 6.8, DARK }, { 58, 4, 9, 0, 34, 3, PALE }, { 34, 12, 6, 0, 45, 6, CLAY }, { 26, 3, 7, 0, 52, 5, PALE }, { 14, 3, 1.4, 0, 27.6, 6.4, GOLD } })
	for x = -3, 3 do
		if x == 0 then continue end
		local c = g * new((x - (if x > 0 then 1 else -1) * 0.18) * 9.2, 0, 0); part(f, Vector3.new(23, 4.4, 4.4), c * new(0, 20, 0) * ang(0, 0, math.pi / 2), PALE, M.SmoothPlastic, TUBE)
		build(f, c, { { 6, 2.6, 6, 0, 7.6, 0, SHADE }, { 6.4, 2.4, 6.4, 0, 31, 0, GOLD }, { 5, 1.4, 5, 0, 14, 0, RED } })
		if math.abs(x) > 1 then part(f, Vector3.new(4.6, 12, 1), g * new((x - (if x > 0 then 1 else -1) * 0.68) * 9.2, 17, 6.8), DARK, M.SmoothPlastic) end
	end
	for x = -4, 4 do vein(f, Vector3.new(3.4, 1.8, 0.5), g * new(x * 6.2, 34, -1.8)) end
	for x = -1, 1 do table.insert(lamps, part(f, Vector3.new(5, 7, 0.6), g * new(x * 9.5, 45, 2.8), rgb(120, 78, 62), M.Neon)) end
	table.insert(lamps, part(f, Vector3.new(7.4, 17, 0.6), g * new(0, 15, 6.1), rgb(196, 128, 78), M.Neon))
	eaves(f, g * new(0, 36, 2), 68, 15, roof)
	eaves(f, g * new(0, 53, 4), 44, 13, roof)
	part(f, Vector3.new(4, 4, 4), g * new(0, 60, 4), GOLD, M.SmoothPlastic, BALL)
	-- Water down the cliff on both sides
	for s = -1, 1, 2 do
		Kit.fall(f, g * new(s * 38, -1, 5), 5, 47)
		build(f, g * new(s * 38, 0, 0), { { 14, 1.6, 12, 0, 0, 1, SHADE }, { 12, 0.4, 10, 0, 0.8, 0.6, rgb(74, 168, 190) }, { 9, 5, 5, 0, 47, 7, CLAY } })
	end
	-- Two stone lions at the foot of the stairs
	for s = -1, 1, 2 do
		build(f, g * new(s * 20, 0, -17) * ang(0, s * 0.2, 0), {
			{ 7, 3, 9, 0, 1.5, 0, SHADE }, { 5, 6, 6, 0, 6, 1, PALE }, { 6.4, 5.6, 5, 0, 10.4, -1.4, SHADE }, { 4.6, 4, 4, 0, 10.6, -3.2, PALE }, { 2.4, 1.4, 1.6, 0, 9.6, -5.4, SHADE }, { 1.5, 4, 1.8, 1.7, 4.6, -3, PALE }, { 1.5, 4, 1.8, -1.7, 4.6, -3, PALE },
		})
	end
	-- The gong: swings when a blow lands, and rings out at a knockout
	local s = facing(o, math.pi / 2, 100, 1)
	for x = -1, 1, 2 do build(f, s * new(x * 11, 0, 0), { { 4, 1.6, 5, 0, 0.6, 0, SHADE }, { 1.8, 20, 1.8, 0, 10, 0, RED }, { 1, 1.6, 1.6, 0, 20.6, 0, GOLD } }) end
	build(f, s, { { 28, 1.8, 2.4, 0, 19.4, 0, RED }, { 6, 1.2, 2.6, 15.6, 20.4, 0, GOLD, 0.35 }, { 6, 1.2, 2.6, -15.6, 20.4, 0, GOLD, -0.35 } })
	local disc: { { p: Part, z: number } } = {}
	for i, d in { { 14.5, 1, rgb(150, 98, 44) }, { 12.6, 1.4, rgb(240, 184, 78) }, { 5, 2.2, rgb(255, 214, 120) } } do disc[i] = { p = part(f, Vector3.new(d[2] :: number, d[1] :: number, d[1] :: number), s, d[3] :: Color3, M.SmoothPlastic, TUBE), z = 0 } end
	local ring = smoke(disc[1].p, "core_main.dds", rgb(255, 226, 150), SAFFRON, 34, 0, 1.1, 0, 1, 0.6); Life.on("ko", function() ring:Emit(2) end)
	Life.on("end", function() ring:Emit(3) end)
	Life.move(s.Position + Vector3.new(0, 10, 0), 14, function(t, put)
		local cf = s * new(0, 19, 0) * ang(math.sin(t * 2.4) * (0.02 + wind * 0.05 + Life.shake * 0.25 + Life.cheer * 0.3), 0, 0) * new(0, -9.4, 0) * ang(0, math.pi / 2, 0)
		for _, d in disc do put(d.p, cf) end
	end)
end

---------------------------------------------------------------- What hangs, flies and falls
-- A long cloth hanging down a cliff; waves run down it.
local function cloth(f: Instance, cf: CFrame, w: number, long: number, c: Color3, late: number)
	part(f, Vector3.new(w + 1.6, 0.7, 0.7), cf, GOLD, M.SmoothPlastic); local list = {}
	for k = 1, 4 do list[k] = part(f, Vector3.new(w, long / 4 + 0.2, 0.25), cf, if k == 2 then c:Lerp(WHITE, 0.7) else c, M.SmoothPlastic) end
	Life.move(cf.Position, long, function(t, put)
		local at = cf
		for k, p in list do
			at *= ang(math.sin(t * (1.6 + wind * 3) - k * 0.9 + late) * (0.05 + wind * 0.2 + Life.shake * 0.15) + (if k == 1 then 0.1 + wind * 0.25 else -0.04), 0, 0)
			put(p, at * new(0, -long / 8, 0))
			at *= new(0, -long / 4, 0)
		end
	end)
end
-- Pennants on a line from a to b.
local function pennants(f: Instance, a: Vector3, b: Vector3, n: number)
	local list, along = {}, CFrame.lookAt(a, b).Rotation
	local function on(u: number): Vector3 return a:Lerp(b, u) - Vector3.new(0, math.sin(u * math.pi) * 7, 0) end
	for k = 1, n do list[k] = { p = part(f, Vector3.new(0.2, 3.4, 2.6), new(a), ({ RED, CREAM, TEAL, SAFFRON })[k % 4 + 1], M.SmoothPlastic), cf = new(on(k / (n + 1))) * along } end
	for k = 1, 4 do
		local p, q = on((k - 1) / 4), on(k / 4)
		part(f, Vector3.new(0.25, 0.25, (q - p).Magnitude), CFrame.lookAt(p:Lerp(q, 0.5), q), DARK, M.SmoothPlastic)
	end
	Life.move(a:Lerp(b, 0.5), (b - a).Magnitude / 2, function(t, put) for k, l in list do put(l.p, l.cf * ang(0, 0, wind * 0.5 + math.sin(t * (2 + wind * 4) + k) * (0.12 + wind * 0.25 + Life.shake * 0.4)) * new(0, -1.7, 0)) end end)
end
-- Kites over the canyon: a body, two wings that beat, and a long tail.
local function kite(f: Instance, mid: Vector3, c: Color3, late: number)
	local body, head = part(f, Vector3.new(2, 0.6, 9), new(mid), c, M.SmoothPlastic), part(f, Vector3.new(3.4, 0.8, 3), new(mid), GOLD, M.SmoothPlastic)
	local wings, tips, tail = {}, {}, {}
	for s = 1, 2 do wings[s] = part(f, Vector3.new(8, 0.3, 5), new(mid), c:Lerp(WHITE, 0.2), M.SmoothPlastic); tips[s] = part(f, Vector3.new(6, 0.3, 3), new(mid), SAFFRON, M.SmoothPlastic) end
	for k = 1, 5 do tail[k] = part(f, Vector3.new(1.8 - k * 0.2, 0.25, 4.4), new(mid), if k % 2 == 0 then c else CREAM, M.SmoothPlastic) end
	Life.move(mid, 34, function(t, put)
		local u = t * (0.35 + wind * 0.1) + late
		local cf = new(mid + Vector3.new(math.sin(u * 0.7) * 10, math.sin(u * 1.3) * 4 - wind * 3, math.sin(u) * 13)) * ang(0.5, 0.9 + late + math.sin(u) * 0.4, math.sin(u * 1.7) * (0.2 + wind * 0.2))
		put(body, cf); put(head, cf * new(0, 0.3, -5))
		for s, w in wings do
			local side = if s == 1 then -1 else 1; local a = cf * new(side, 0, -1.4) * ang(0, side * -0.2, side * (0.2 + math.sin(t * (2 + wind * 5) + late) * 0.22))
			put(w, a * new(side * 4, 0, 0)); put(tips[s], a * new(side * 8, 0, 0.6) * ang(0, side * -0.3, side * 0.25) * new(side * 2.6, 0, 0))
		end
		local at = cf * new(0, 0, 4.5)
		for k, p in tail do at *= ang(math.sin(t * 2.2 - k * 0.8 + late) * 0.22, math.sin(t * (1.6 + wind * 2) - k * 0.7) * 0.3, 0); put(p, at * new(0, 0, 2.2)); at *= new(0, 0, 4.3) end
	end)
end
-- Rocks come down the terraces: at a knockout where the player looks, and now and then by themselves.
local function rocks(f: Instance, o: Vector3)
	local rng = Random.new(19); local host = unseen(f, Vector3.new(26, 5, 10), new(o))
	local dust = smoke(host, "smoke_main.dds", CREAM, OCHRE, 30, 0, 3.4, 6, 0, 0.15); dust.SpreadAngle = Vector2.new(60, 60); local list = {}
	for i = 1, Quality.n(16) do
		local s = rng:NextNumber(4, 9)
		list[i] = { p = part(f, Vector3.new(s * 1.2, s, s), new(o - Vector3.new(0, 20, 0)), if i % 3 == 0 then CLAY elseif i % 3 == 1 then OCHRE else CREAM, M.SmoothPlastic), a = rng:NextNumber(-0.17, 0.17), late = rng:NextNumber(0, 1.3), s = s, spin = rng:NextNumber(2, 5) }
	end
	local side, start, want, due, thrown = -3, -100, false, 16, 0; Life.on("ko", function() want = true end); Life.on("end", function() want = true end)
	Life.move(o, 1000, function(t, put)
		if due < t - 60 or due > t + 60 then due = t + 14 end
		if want or t > due then
			want, due, start, thrown = false, t + rng:NextNumber(24, 34), t, 0; local look = workspace.CurrentCamera.CFrame.LookVector; local best = -2
			for _, k in { -6, -5, -3, 2, 6 } do local d = look:Dot(at(k * SEG, 1)); if d > best then best = d; side = k end end
		end
		local u = t - start
		if u > 6 then return end
		-- Dust where they strike: on the third terrace, then on the first
		if thrown < 2 and u > 0.5 + thrown * 1.3 then host.CFrame = facing(o, side * SEG, if thrown == 0 then 146 else 100, if thrown == 0 then 34 else 10); thrown += 1; dust:Emit(Quality.n(12)) end
		for _, r in list do
			local k = math.clamp((u - r.late) / 3, 0, 1)
			if k <= 0 or u > 5.8 then put(r.p, new(o - Vector3.new(0, 20, 0))); continue end
			local far = 168 - k * 70; local p = at(side * SEG + r.a, far); local y = TOP[1]
			for i, s in STEP do if far > s then y = TOP[i] end end
			-- It leaps from each edge and lands on the next terrace
			local edge = if far > 150 then 0 elseif far > 126 then (150 - far) / 24 elseif far > 104 then (126 - far) / 22 else 1
			local drop = if far > 126 and far < 150 then 14 elseif far > 104 and far < 126 then 13 else 0; local sink = math.clamp((u - r.late - 3) / 1.6, 0, 1)
			put(r.p, new(o + Vector3.new(p.X, y + drop * (1 - edge * edge) + math.sin(edge * math.pi) * 3 + r.s * 0.4 - sink * 9, p.Z)) * ang(k * 3 * r.spin, r.a * 20, k * 2 * r.spin))
		end
	end)
end
-- White herons cross the canyon now and then, but not in the storm.
local function herons(f: Instance, o: Vector3)
	local list = {}
	for i = 1, 7 do list[i] = { part(f, Vector3.new(0.9, 0.9, 4.4), new(o), WHITE, M.SmoothPlastic), part(f, Vector3.new(4.4, 0.25, 1.8), new(o), WHITE, M.SmoothPlastic), part(f, Vector3.new(4.4, 0.25, 1.8), new(o), WHITE, M.SmoothPlastic) } end
	local away = false
	Life.move(o, 1000, function(t, put)
		local n, u = t // 23, t % 23
		local hide = u > 16.5 or wind > 0.4 -- they wait below the ground
		if hide and away then return end
		away = hide
		for i, b in list do
			local v = (i - 4) * 0.05; local a = n * 2.1 + 2.2 + u * 0.115 - math.abs(v)
			local cf = new(o + at(a, 128 + v * 130, 38 + math.sin(u * 0.4 + i) * 2.5 - (if hide then 90 else 0))) * ang(0, -a + math.pi, 0)
			local beat = math.sin(t * 5 + i * 0.8) * 0.5; put(b[1], cf); for s = -1, 1, 2 do put(b[if s < 0 then 2 else 3], cf * ang(0, 0, s * beat) * new(s * 2.4, 0, 0)) end
		end
	end)
end
-- The storm: a wall of dust far off, and gusts that sweep over the pit. In the last round jade dust rises instead.
local function weather(f: Instance, o: Vector3)
	local east = ang(0, 0, -math.pi / 2) -- blows out of the west
	local wall = smoke(unseen(f, Vector3.new(30, 1, 220), new(o + Vector3.new(-176, 18, 0)) * east), "smoke_main.dds", rgb(240, 184, 116), rgb(212, 146, 90), 74, 3.4, 9, 8, 0, 0.28)
	local gusts = smoke(unseen(f, Vector3.new(22, 1, 150), new(o + Vector3.new(-92, 14, 0)) * east), "smoke_main.dds", rgb(246, 206, 146), rgb(226, 170, 106), 26, 6, 4.4, 42, 0, 0.55)
	local grit = smoke(unseen(f, Vector3.new(16, 1, 120), new(o + Vector3.new(-72, 9, 0)) * east), "sparkles_main.dds", rgb(255, 226, 170), rgb(230, 176, 110), 0.55, 11, 3, 52, 0, 0.1)
	-- Dust pours over the edge of the other three sides
	local over = {}
	for i, a in { -math.pi / 2, 0.75, math.pi / 2 + 0.55 } do
		over[i] = smoke(unseen(f, Vector3.new(16, 1, 130), new(o + at(a, 152, 50)) * ang(0, -a, 0) * ang(0, 0, 1.45)), "smoke_main.dds", rgb(240, 192, 126), rgb(222, 164, 104), 52, 1.9, 6, 9, 0, 0.12)
	end
	local motes = smoke(unseen(f, Vector3.new(170, 1, 170), new(o + Vector3.new(0, 2, 0))), "sparkles_main.dds", GLOW, rgb(60, 200, 150), 0.7, Quality.n(7), 7, 3, 1, 0.1)
	motes.SpreadAngle = Vector2.new(40, 40); local now = 1
	Life.on("round", function(info)
		now = info.round or 1; wall.Enabled, motes.Enabled = now == 2, now >= 3; gusts.Enabled, grit.Enabled = now == 2, now == 2
		for _, e in over do e.Enabled = now == 2 end
		wind, asleep = if now == 2 then 1 else 0.3, if now >= 3 then GLOW else rgb(60, 104, 82)
		for _, j in jade do j.p.Color = if now >= 3 then GLOW elseif j.eye then asleep else JADE end
		for _, p in lamps do p.Color = if now >= 2 then LAMP else rgb(214, 168, 120) end
	end)
	Life.move(o, 1000, function(t)
		if now ~= 2 then return end
		-- Half a minute from gust to gust, with a lull between
		local k = 0.5 + 0.5 * math.sin(t * 0.24); wind = 0.45 + 0.55 * k; local on = k > 0.3
		if gusts.Enabled ~= on then gusts.Enabled = on end
	end)
end

---------------------------------------------------------------- All of it
return function(o: Vector3, f: Instance): Vector3?
	Scene.light(HOURS[1])
	Life.begin()
	Life.hours(HOURS)
	table.clear(jade); table.clear(lamps); local rng = Random.new(5)
	Kit.paint(o, f, { from = 60, side = 112, depth = 28, height = height, top = top, water = function(x, z) return math.abs(math.atan2(z, x)) > OPEN and math.abs(x - river(z)) < 13 end })
	Kit.rim(f, o, 62.5, rgb(206, 186, 154), M.SmoothPlastic, function(a) return if math.floor(a / 0.4) % 2 == 0 then rgb(88, 190, 130) else rgb(236, 180, 90) end)
	faces(f, o, rng)
	guardian(f, o)
	temple(f, o)
	beyond(f, o)
	caravan(f, o)
	-- The north: the great crane on the second terrace, a small one beside it, rails above and below
	local north = -math.pi / 2; local block = { { 11, 8, 8, 0, -5, 0, CREAM }, { 11.4, 1, 8.4, 0, -3.4, 0, RED }, { 1, 8.4, 8.4, 0, -5, 0, RED } } :: { { any } }
	crane(f, facing(o, north, 114, TOP[2]) * ang(0, math.pi / 2, 0) * ang(0, -0.35, 0), 32, 34, 19, 11, block, 1.5)
	crane(f, facing(o, north + 0.72, 114, TOP[2]) * ang(0, 0.9, 0), 24, 22, 10, 7, { { 7, 6, 6, 0, -4, 0, CLAY }, { 7.3, 1, 6.3, 0, -3, 0, TEAL } }, 4)
	rails(f, o, 98, TOP[1], 1, 6)
	rails(f, o, 140, TOP[3], -1, 4)
	local crew = {}; for k = -13, 13 do if math.abs(k) > 1 then table.insert(crew, facing(o, north + k * 0.062 + rng:NextNumber(-0.012, 0.012), 88 + math.abs(k) % 2 * 2.4, TOP[1])) end end
	People.crowd(f, crew, rng)
	People.drum(f, facing(o, north, 90, TOP[1]), 7)
	-- Pilgrims before the temple
	local monks = {}; for k = -5, 5 do if math.abs(k) > 1 then table.insert(monks, facing(o, math.pi / 2 + k * 0.055, 92 + k % 2 * 3, 1.4)) end end
	People.crowd(f, monks, rng, { SAFFRON, rgb(216, 92, 48), TEAL })
	-- Cloths down the cliffs, lamps along the edges, blocks waiting to be taken away
	for i, c in { { -5, 3, RED }, { -3, 3, TEAL }, { -2, 2, SAFFRON }, { 2, 2, TEAL }, { 3, 3, RED }, { 5, 3, SAFFRON }, { 6, 2, RED }, { -6, 2, TEAL } } do
		local k, l = c[1] :: number, c[2] :: number
		cloth(f, facing(o, k * SEG, STEP[l] - 4, TOP[l] + 0.6) * new(0, 0, 0), 6, if l == 3 then 12 else 9, c[3] :: Color3, i)
	end
	for k = -6, 6 do
		if math.abs(k) > 1 and k ~= 4 then
			for s = -1, 1, 2 do local cf = facing(o, k * SEG, STEP[1] + 2, TOP[1]) * new(s * 14, 0, 0); if math.abs((cf.Position - o).X) > 50 or cf.Position.Z < o.Z then lamp(f, cf) end end
		end
	end
	for i = 1, 12 do
		local a = i / 12 * TAU + 0.26 + rng:NextNumber(-0.08, 0.08); local cf = new(o + at(a, 75)) * ang(0, -a + rng:NextNumber(-0.4, 0.4), 0); local s = rng:NextNumber(2.4, 3.4)
		build(f, cf, { { s, s, s * 2, 0, s / 2, 0, CREAM:Lerp(OCHRE, rng:NextNumber()) }, { s, s * 0.8, s, s * 1.3, s * 0.4, s, CLAY:Lerp(CREAM, rng:NextNumber()), 0, 0.5 } })
	end
	kite(f, o + at(-0.72, 128, 50), RED, 0); kite(f, o + at(2.42, 124, 44), TEAL, 2); kite(f, o + at(0.8, 130, 52), rgb(150, 76, 160), 4)
	for _, l in { { -1.96, 128, 36, -1.57, 116, 52 }, { -1.57, 116, 52, -1.0, 128, 38 }, { 0.72, 108, 33, 1.22, 132, 40 }, { 1.92, 132, 40, 2.36, 108, 33 } } do pennants(f, o + at(l[1], l[2], l[3]), o + at(l[4], l[5], l[6]), 9) end
	rocks(f, o)
	herons(f, o)
	weather(f, o)
	return o + Vector3.new(38, 4, 128)
end

