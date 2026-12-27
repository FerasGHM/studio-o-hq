--!strict
-- Tidewatch Pools: a pearl-fishers' harbour in a warm lagoon on regatta day. The ring is the beach in its middle.
--   north  the great fall: a cliff with the water temple astride its lip, a red bridge, a rainbow in the spray
--   west   the open sea: junks under coloured sails, and a whale that leaps every half minute
--   east   the harbour town on stilts, with awnings, paper koi and people cheering on the jetty
--   south  the moon gate on its islet with the great pearl floating in it, a lighthouse behind
-- Two dragon boats race round it all. Round 1 is a bright morning, round 2 a warm shower that passes,
-- round 3 a golden evening that sinks into dusk while the lagoon begins to glow.
local Kit = require(script.Parent.Kit)
local Life = require(script.Parent.Life)
local People = require(script.Parent.People)
local Quality = require(script.Parent.Parent.Parent.fx.Quality)
local Scene, part, smoke, at, facing, smooth, rgb = Kit.Scene, Kit.part, Kit.smoke, Kit.at, Kit.facing, Kit.smooth, Kit.rgb
local M, BALL, TUBE, WHITE, BLACK, GOLD, WOOD, TAU = Kit.M, Kit.BALL, Kit.TUBE, Kit.WHITE, Kit.BLACK, Kit.GOLD, Kit.WOOD, Kit.TAU
local CORAL, TEAL, SUN, CREAM, PEARL, LAMP, GLOW = rgb(236, 92, 74), rgb(24, 142, 150), rgb(250, 190, 70), rgb(246, 236, 214), rgb(236, 184, 204), rgb(255, 204, 120), rgb(110, 255, 226)
local PLAIN = M.SmoothPlastic
local NORTH, SOUTH = -math.pi / 2, math.pi / 2
local ang = CFrame.Angles

-- Morning, shower, evening; then what the shower and the evening turn into while the round goes on.
local function hours(): ({ Scene.Light }, { [number]: Scene.Light })
	return {
		{ clock = 12.7, bright = 2.2, expose = 0.02, ambient = rgb(130, 134, 138), outdoor = rgb(150, 156, 160), air = rgb(196, 236, 246), decay = rgb(120, 190, 214), haze = 1, density = 0.24, glare = 0.2, tint = rgb(255, 252, 244), sat = 0.14, contrast = 0.1 },
		{ clock = 14.2, bright = 1.2, expose = 0.02, ambient = rgb(128, 138, 152), outdoor = rgb(140, 152, 168), air = rgb(150, 176, 194), decay = rgb(104, 132, 154), haze = 2.4, density = 0.42, glare = 0, tint = rgb(236, 246, 255), sat = 0.04, contrast = 0.08 },
		{ clock = 17.7, bright = 2, expose = 0.05, ambient = rgb(138, 122, 116), outdoor = rgb(160, 144, 134), air = rgb(255, 208, 142), decay = rgb(226, 130, 90), haze = 1.6, density = 0.26, glare = 0.5, tint = rgb(255, 246, 230), sat = 0.14, contrast = 0.1 },
	}, {
		[2] = { clock = 14.9, bright = 2.1, expose = 0.03, ambient = rgb(128, 134, 138), outdoor = rgb(146, 154, 158), air = rgb(206, 238, 240), decay = rgb(140, 196, 210), haze = 1, density = 0.22, glare = 0.3, tint = rgb(255, 250, 238), sat = 0.16, contrast = 0.1 },
		[3] = { clock = 18.1, bright = 1.8, expose = 0.1, ambient = rgb(130, 126, 146), outdoor = rgb(150, 146, 168), air = rgb(238, 140, 132), decay = rgb(96, 92, 150), haze = 1.6, density = 0.26, glare = 0.3, tint = rgb(255, 244, 242), sat = 0.14, contrast = 0.1 },
	}
end
local RAIN = 24 -- seconds the shower of round 2 lasts
local weather = { rain = 0, round = 1, dark = false }
-- The wind: always a breeze, now and then a gust, more of it in the rain.
local function wind(t: number): number
	local k = t % 23
	return 0.5 + math.sin(t * 0.5) * 0.15 + smooth(0, 1.5, k) * (1 - smooth(3, 6, k)) * 0.9 + weather.rain * 0.4 + Life.shake * 0.5
end

---------------------------------------------------------------- Land
-- Steep green rocks in the lagoon: angle, distance, height, radius. The first carries the lighthouse.
local KARST = {
	{ SOUTH + 0.52, 158, 26, 21 }, { SOUTH - 0.5, 178, 58, 25 }, { SOUTH - 0.68, 150, 30, 15 }, { SOUTH + 0.82, 200, 62, 24 }, { SOUTH + 0.12, 214, 34, 17 },
	{ math.pi - 0.62, 176, 60, 21 }, { math.pi - 0.5, 206, 34, 17 }, { math.pi + 0.66, 186, 52, 22 }, { math.pi + 0.8, 160, 26, 14 }, { 0.72, 172, 58, 22 }, { -0.62, 196, 66, 25 },
}
for _, k in KARST do local p = at(k[1], k[2]); table.insert(k, p.X); table.insert(k, p.Z) end
local ISLES = { 0.8, 2.36, 3.94, 5.48 } -- small beaches with palms, between the four views
local LIP, LEDGE = 31, 13 -- heights of the fall: where it leaps, where it breaks
local function height(x: number, z: number, r: number): number
	local n = math.noise(x * 0.03, z * 0.03, 6); local a = math.atan2(z, x); local h = 0.6 - smooth(66, 78, r + n * 9) * 6 - smooth(96, 140, r) * 12
	for _, i in ISLES do local p = at(i, 77); h = math.max(h, 2.6 - smooth(5, 15, math.sqrt((x - p.X) ^ 2 + (z - p.Z) ^ 2) + n * 4) * 10) end
	-- The cliff in the north curves round the fall. In its middle a notch, and a ledge below.
	if z < -95 then
		local u, v = math.abs(x), -z
		local edge = 150 - (u / 84) ^ 2 * 22 + math.noise(x * 0.09, 3, 5) * 9; local crown = 50 + n * 12 + math.noise(x * 0.07, z * 0.07, 2) * 8
		if u < 19 then crown = LIP - 2 end
		h = math.max(h, crown * smooth(edge - 4, edge + 3, v) * (1 - smooth(92, 112, u)) - 2)
		if u < 30 and v > 131 then h = math.max(h, LEDGE) end
		if u > 32 and u < 60 and v > 128 then h = math.max(h, 20) end -- for the side temples
	end
	-- The hill behind the town
	if x > 100 then h = math.max(h, (34 + n * 16) * smooth(158, 188, r) * (1 - smooth(0.3, 0.52, math.abs(a))) - 3) end
	for _, k in KARST do
		local dx, dz, wide = x - k[5], z - k[6], k[4]
		if dx * dx + dz * dz > wide * wide * 5 then continue end
		local d = math.sqrt(dx * dx + dz * dz) * (1 + n * 0.3 + math.noise(x * 0.1, z * 0.1, 3) * 0.35) / wide
		if d < 1.3 then h = math.max(h, (k[3] + n * 12) * (1 - smooth(0.62, 1, d) * 0.82 - smooth(1, 1.25, d) * 0.4) * (1 - 0.12 * d * d)) end
	end
	return math.max(h, 2.4 - smooth(20, 32, math.sqrt(x * x + (z - 124) ^ 2) + n * 8) * 12) -- the islet of the moon gate
end
local function top(x: number, z: number, h: number): Enum.Material
	local n = math.noise(x * 0.06, z * 0.06, 9); local r = math.sqrt(x * x + z * z)
	if h < 2 then return M.Sand elseif r < 100 then return if n > -0.1 then M.LeafyGrass else M.Sand end
	-- Green where it is flat, pale rock where it falls away.
	local steep = math.max(math.abs(height(x + 3, z, r) - h), math.abs(height(x, z + 3, r) - h))
	return if steep < 4.4 + n * 9 then M.LeafyGrass elseif (h + n * 14) % 17 < 6 then M.Rock else M.Limestone
end

---------------------------------------------------------------- Buildings and boats
-- Something built of many parts that moves as one: { x, y, z, its place, colour }.
type Model = { { p: Part, cf: CFrame } }
local function model(f: Instance, size: number, list: { { any } }): Model
	local out = {}
	for i, b in list do out[i] = { p = part(f, Vector3.new(b[1], b[2], b[3]) * size, CFrame.new(0, -60, 0), b[5], PLAIN), cf = CFrame.new(b[4].Position * size) * b[4].Rotation } end
	return out
end
-- A band of light or water between two places on a host.
local function band(host: Part, a: CFrame, b: CFrame, wide0: number, wide1: number, segments: number): Beam
	local p, q, e = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	p.CFrame, q.CFrame, p.Parent, q.Parent = a, b, host, host
	e.Attachment0, e.Attachment1, e.FaceCamera, e.Segments, e.Width0, e.Width1, e.Parent = p, q, true, segments, wide0, wide1, host
	return e
end
local function unseen(f: Instance, size: Vector3, cf: CFrame): Part
	local p = part(f, size, cf, BLACK, PLAIN); p.Transparency = 1
	return p
end
-- A roof in two slopes, steep above and flat at the eaves. cf is the middle of its lower edge; the ridge runs along x.
local function roof(f: Instance, cf: CFrame, w: number, d: number, h: number, color: Color3)
	for s = -1, 1, 2 do
		part(f, Vector3.new(w, 0.7, d * 0.3), cf * CFrame.new(0, h * 0.14, s * d * 0.38) * ang(s * 0.3, 0, 0), color, PLAIN)
		part(f, Vector3.new(w * 0.86, 0.7, math.sqrt((d * 0.27) ^ 2 + (h * 0.7) ^ 2) + 0.6), cf * CFrame.new(0, h * 0.62, s * d * 0.135) * ang(s * math.atan2(h * 0.7, d * 0.27), 0, 0), color:Lerp(WHITE, 0.1), PLAIN)
		part(f, Vector3.new(1, h * 0.32, 1), cf * CFrame.new(s * w * 0.43, h * 1.06, 0) * ang(0, 0, s * -0.5), GOLD, PLAIN)
	end
	part(f, Vector3.new(w * 0.88, 0.9, 1), cf * CFrame.new(0, h, 0), color:Lerp(BLACK, 0.35), PLAIN)
	part(f, Vector3.new(w * 0.78, h * 0.56, d * 0.3), cf * CFrame.new(0, h * 0.3, 0), CREAM, PLAIN)
end
local lamps: { { p: Part, from: number, on: Color3, off: Color3 } } = {} -- lit from this round on; 4 is dusk
local function lamp(p: Part, from: number, on: Color3, off: Color3) table.insert(lamps, { p = p, from = from, on = on, off = off }) end
local ROOFS = { TEAL, rgb(38, 116, 160), CORAL, TEAL }
local WALLS = { CREAM, rgb(250, 214, 150), rgb(244, 160, 130), rgb(170, 216, 204), CREAM }
-- A house on stilts, its floor at cf, with a striped awning over the front.
local function house(f: Instance, cf: CFrame, w: number, rng: Random)
	local h, d = rng:NextNumber(6, 7.5), w * 0.8
	local wall, tiles = WALLS[rng:NextInteger(1, #WALLS)], ROOFS[rng:NextInteger(1, #ROOFS)]
	part(f, Vector3.new(w + 4, 0.8, d + 5), cf * CFrame.new(0, -0.4, -0.5), rgb(178, 132, 90), M.WoodPlanks)
	for s = -1, 1, 2 do part(f, Vector3.new(1, 18, 1), cf * CFrame.new(s * (w / 2 + 1), -9, -d / 2 - 1.6), WOOD, M.Wood) end
	local floors = if rng:NextNumber() < 0.5 then 2 else 1
	for k = 0, floors - 1 do
		local s, y = 1 - k * 0.22, k * h
		part(f, Vector3.new(w * s, h, d * s), cf * CFrame.new(0, y + h / 2, 0), wall, PLAIN)
		if k == 0 and floors == 2 then part(f, Vector3.new(w + 2.4, 0.6, d + 2.4), cf * CFrame.new(0, h, 0), tiles, PLAIN) end
		for x = -1, 1 do
			if k == 0 and x == 0 then part(f, Vector3.new(w * 0.22, h * 0.62, 0.3), cf * CFrame.new(0, h * 0.31, -d / 2 - 0.1), rgb(112, 66, 52), PLAIN); continue end
			if k == 1 and x == 0 then continue end
			lamp(part(f, Vector3.new(w * 0.19, h * 0.4, 0.3), cf * CFrame.new(x * w * s * 0.31, y + h * 0.52, -d * s / 2 - 0.1), rgb(70, 110, 124), M.Neon), rng:NextInteger(2, 4), LAMP, rgb(70, 110, 124))
		end
	end
	roof(f, cf * CFrame.new(0, floors * h - 0.2, 0), (w + 5) * (1.12 - floors * 0.12), (d + 5) * (1.12 - floors * 0.12), 5, tiles)
	local stripe = if tiles == CORAL then SUN else CORAL
	for k = -2, 2 do part(f, Vector3.new(w * 0.2, 0.25, 4), cf * CFrame.new(k * w * 0.2, h * 0.74, -d / 2 - 1.8) * ang(-0.42, 0, 0), if k % 2 == 0 then stripe else WHITE, PLAIN) end
end
-- An open hall of red columns under two roofs, for the temple.
local function hall(f: Instance, cf: CFrame, w: number, h: number, d: number, n: number)
	part(f, Vector3.new(w + 2, 1.6, d + 2), cf * CFrame.new(0, -0.4, 0), CREAM, M.Limestone)
	for k = 0, n do for s = -1, 1, 2 do part(f, Vector3.new(1.5, h, 1.5), cf * CFrame.new((k / n - 0.5) * w, h / 2, s * d * 0.42), rgb(214, 62, 48), PLAIN) end end
	part(f, Vector3.new(w + 1, 1.4, 0.6), cf * CFrame.new(0, h - 1, -d * 0.42 - 0.7), TEAL:Lerp(WHITE, 0.2), PLAIN)
	roof(f, cf * CFrame.new(0, h, 0), w + 9, d + 8, 5.4, TEAL)
	part(f, Vector3.new(w * 0.56, 5, d * 0.5), cf * CFrame.new(0, h + 5.4, 0), CREAM, PLAIN)
	for x = -1, 1 do lamp(part(f, Vector3.new(w * 0.1, 2.6, 0.3), cf * CFrame.new(x * w * 0.17, h + 5.8, -d * 0.25 - 0.1), LAMP, M.Neon), 1, LAMP, LAMP) end
	roof(f, cf * CFrame.new(0, h + 7.6, 0), w * 0.66 + 5, d * 0.6 + 5, 5, TEAL)
	for s = -1, 1, 2 do part(f, Vector3.new(1.6, 2, 1.6), cf * CFrame.new(s * (w / 2 + 2.6), h - 1.6, -d / 2 - 2), LAMP, M.Neon) end
end

---------------------------------------------------------------- North: the great fall
-- A sheet of water from one height to another, with threads of foam and lighter pieces that fall down it.
local function fall(f: Instance, cf: CFrame, w: number, high: number, low: number, threads: number, bits: number)
	local h = high - low; local mid = cf * CFrame.new(0, low + h / 2, 0); part(f, Vector3.new(w, h, 1), mid, rgb(96, 196, 222), PLAIN)
	part(f, Vector3.new(w * 0.9, 0.9, 4), cf * CFrame.new(0, high, 1.4), rgb(190, 238, 246), PLAIN)
	for k = 1, threads do
		local x = ((k - 0.5) / threads - 0.5) * w * 0.9
		local foam = band(unseen(f, Vector3.one, mid), CFrame.new(x, h / 2, -0.8), CFrame.new(x, -h / 2, -1.2), w / threads * 1.2, w / threads * 1.7, 1)
		foam.Texture, foam.TextureMode = "rbxasset://textures/particles/smoke_main.dds", Enum.TextureMode.Wrap
		foam.TextureLength, foam.TextureSpeed, foam.Transparency, foam.LightInfluence = 30 + k % 3 * 7, 0.8 + k % 2 * 0.3, NumberSequence.new(0.1), 0.5
	end
	local rng = Random.new(bits + threads); local list = {}
	for i = 1, Quality.n(bits) do
		local long = rng:NextNumber(0.16, 0.3) * h
		list[i] = { p = part(f, Vector3.new(rng:NextNumber(0.5, 1.5), long, 0.4), mid, WHITE, PLAIN), x = (rng:NextNumber() - 0.5) * w * 0.9, long = long, from = rng:NextNumber(), pace = rng:NextNumber(0.55, 0.75) }
	end
	Life.move(mid.Position, h, function(t, put) for _, b in list do local k = (b.from + t * b.pace) % 1; put(b.p, cf * CFrame.new(b.x, high - b.long / 2 - (h - b.long) * k ^ 1.4, -0.7)) end end)
	smoke(unseen(f, Vector3.new(w, 1, 3), cf * CFrame.new(0, low, -3)), "smoke_main.dds", WHITE, rgb(220, 244, 255), 6 + w * 0.25, 2.2, 2.6, 5, 0.15, 0.5)
end
local function temple(f: Instance, o: Vector3): () -> ()
	local n = CFrame.new(o) * ang(0, math.pi, 0) -- +z runs away from the ring, to the north
	fall(f, n * CFrame.new(0, 0, 145), 24, LIP, LEDGE, 5, 14)
	fall(f, n * CFrame.new(0, 0, 129), 38, LEDGE, -1.5, 5, 12)
	for s = -1, 1, 2 do fall(f, n * CFrame.new(s * 71, 0, 128) * ang(0, s * -0.3, 0), 7, 44, -1.5, 2, 4); hall(f, n * CFrame.new(s * 46, 21, 134) * ang(0, s * -0.2, 0), 17, 7, 10, 3) end
	hall(f, n * CFrame.new(0, LIP + 1.2, 152), 32, 8, 13, 6)
	-- The bridge between the side temples, in front of the upper fall
	for k = -6, 6 do
		local x, y = k * 5.7, 21 + (1 - (k / 6.5) ^ 2) * 4.4
		local cf = n * CFrame.new(x, y, 127) * ang(0, 0, -k / 6.5 * 0.24); part(f, Vector3.new(5.9, 0.8, 4.6), cf, rgb(150, 60, 48), PLAIN)
		part(f, Vector3.new(5.9, 0.5, 0.5), cf * CFrame.new(0, 2.6, -2.2), CORAL, PLAIN)
		if k % 2 == 0 then part(f, Vector3.new(0.8, 3.6, 0.8), cf * CFrame.new(0, 1.4, -2.2), CORAL, PLAIN) end
	end
	-- The rainbow: five bands standing in the spray
	local bands = {}
	for k, c in { rgb(255, 92, 92), rgb(255, 176, 72), rgb(250, 240, 110), rgb(96, 220, 150), rgb(110, 150, 255) } do
		local wide = 58 - k * 2
		local arc = band(unseen(f, Vector3.one, n * CFrame.new(56, -2, 112)), CFrame.new(-wide, 0, 0) * ang(0, 0, math.pi / 2), CFrame.new(wide, 0, 0) * ang(0, 0, -math.pi / 2), 2.2, 2.2, 24)
		arc.CurveSize0, arc.CurveSize1, arc.Color, arc.LightEmission, arc.LightInfluence = wide * 1.02, wide * 1.02, ColorSequence.new(c), 0.5, 0
		bands[k] = arc
	end
	return function()
		local clear = if weather.rain > 0.5 or weather.dark then 1 elseif weather.round == 1 then 0.5 elseif weather.round == 2 then 0.1 else 0.35
		for _, b in bands do b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, clear), NumberSequenceKeypoint.new(0.78, clear), NumberSequenceKeypoint.new(1, 1) }) end
	end
end

---------------------------------------------------------------- West: the sea
-- The whale leaps every half minute, and at once at a knockout. Its body follows an arch over the water.
local function whale(f: Instance, o: Vector3)
	local mid = CFrame.new(o + at(math.pi + 0.1, 158, -3)) * ang(0, math.pi / 2 - 0.1, 0)
	local HIGH, HALF = 29, 26
	local path, long, last = {}, 0, Vector3.new(-HALF * 1.45, -99, 0)
	for i = -HALF * 145, HALF * 145 do
		local s = i / 100
		local p = Vector3.new(s, HIGH * (1 - (s / HALF) ^ 2), 0)
		if path[1] then long += (p - last).Magnitude end
		if long >= #path then table.insert(path, p) end -- one point for every stud along it
		last = p
	end
	local BACK, BELLY = rgb(48, 92, 140), rgb(226, 236, 240)
	local list: { { any } } = { { 1, 3.4, 4, CFrame.new(0, 5.4, 0) * ang(0.4, 0, 0), BACK, 33 } } -- the last number: how far behind the nose
	for i, s in { { 10, 7.4 }, { 13, 10.4 }, { 14.5, 12 }, { 13.6, 11.4 }, { 11, 9 }, { 7.8, 6.4 }, { 4.8, 4 }, { 3, 2.6 } } do
		table.insert(list, { s[1], s[2], 6.6, CFrame.new(0, 0.8, 0), BACK, i * 5.6 })
		if i < 7 then table.insert(list, { s[1] * 0.86, s[2] * 0.5, 6.7, CFrame.new(0, -s[2] * 0.36, 0), BELLY, i * 5.6 }) end
	end
	for s = -1, 1, 2 do
		table.insert(list, { 10, 1, 4.6, CFrame.new(s * 9, -2.6, 1.5) * ang(0, s * -0.5, s * -0.35), BACK, 16 })
		table.insert(list, { 8, 0.9, 4.4, CFrame.new(s * 4, 0.8, 1.6) * ang(0, s * -0.45, 0), BACK, 50 })
		table.insert(list, { 0.5, 1.4, 1.4, CFrame.new(s * 6.6, -0.4, 0), rgb(20, 26, 40), 10 })
	end
	local body = model(f, 1, list)
	local host = unseen(f, Vector3.new(9, 1, 9), mid)
	local splash = smoke(host, "smoke_main.dds", WHITE, rgb(206, 238, 250), 15, 0, 2.8, 34, 0.2, 0.15)
	splash.SpreadAngle, splash.Acceleration = Vector2.new(34, 34), Vector3.new(0, -22, 0)
	local began, due, hit = -100, 0, 0
	Life.on("ko", function() due = 0 end)
	local function place(k: number): Vector3 return path[math.clamp(k // 1 + 1, 1, #path)] end
	Life.move(mid.Position, 70, function(t, put)
		local s = (t - began) * 25
		if s > long + 48 then
			if due < 1 or t > due then began, due, hit = t, t + 30, 0 end
			return
		end
		for i, b in body do local k = math.clamp(s - list[i][6], 0, long - 6); local p = place(k):Lerp(place(k + 1), k % 1); put(b.p, mid * CFrame.lookAt(p, p + place(k + 4) - place(k)) * ang(0, 0, 0.5) * b.cf) end
		-- A burst of water where it comes out and a greater one where it falls back
		local x = place(s - 5).X
		if (hit == 0 and x > -HALF) or (hit == 1 and x > HALF) then hit += 1; host.CFrame = mid * CFrame.new(HALF * (hit * 2 - 3), 3, 0); splash:Emit(Quality.n(hit * 22)) end
	end)
end
-- Junks with ribbed sails cross the sea at four distances.
local function junks(f: Instance, o: Vector3)
	for i, c in { { 116, CORAL, 0.85 }, { 133, SUN, 1.05 }, { 188, TEAL, 1.5 }, { 212, WHITE, 1.8 } } do
		local r, color, wood = c[1] :: number, c[2] :: Color3, rgb(126, 70, 52)
		local list: { { any } } = {
			{ 6, 3, 16, CFrame.new(0, 0.6, 0), wood }, { 5, 2.6, 6, CFrame.new(0, 2, -9.4) * ang(0.36, 0, 0), wood }, { 5.6, 3.4, 6, CFrame.new(0, 2.6, 9) * ang(-0.3, 0, 0), wood },
			{ 6.3, 0.6, 16.2, CFrame.new(0, 1.9, 0), GOLD }, { 4.4, 3, 4.6, CFrame.new(0, 5.4, 8.4), CREAM }, { 5.6, 0.7, 6, CFrame.new(0, 7.2, 8.4), color },
		}
		for m, z in { -4.6, 3.4 } do
			local tall = 11 + m * 4
			table.insert(list, { 0.6, tall + 3, 0.6, CFrame.new(0, tall / 2 + 2, z), WOOD })
			for k = 0, 2 do table.insert(list, { 0.5, tall / 3 - 0.5, 8.6 - k * 1.5, CFrame.new(0.5, 4 + (k + 0.5) * tall / 3, z + 0.8 + k * 0.5) * ang(-0.08 * k, 0, 0), if k == 1 and color ~= WHITE then color:Lerp(WHITE, 0.65) else color }) end
		end
		local ship = model(f, c[3] :: number, list)
		Life.move(o + at(math.pi, r * 0.8), r * 0.75, function(t, put)
			local turn = t * 2.6 / r + i * 4.3; local a = math.pi + math.sin(turn) * 0.74
			-- It comes about slowly at either end of its way.
			local cf = CFrame.new(o + at(a, r, -0.9 + math.sin(t * 0.8 + i) * 0.3)) * ang(0, -a + math.pi / 2 + math.clamp(math.cos(turn) * 5, -1, 1) * math.pi / 2, 0) * ang(math.sin(t * 0.7 + i) * 0.03, 0, 0.03 + wind(t) * 0.05)
			for _, p in ship do put(p.p, cf * p.cf) end
		end)
	end
end

---------------------------------------------------------------- South: the moon gate
local function moon(f: Instance, o: Vector3)
	local foot = facing(o, SOUTH, 124, 2); local mid = foot * CFrame.new(0, 21, 0); local R = 18
	for k = 1, 28 do
		local a = k / 28 * TAU
		local cf = mid * CFrame.new(math.cos(a) * R, math.sin(a) * R, 0) * ang(0, 0, a + math.pi / 2)
		part(f, Vector3.new(4.6, 4, 5), cf, CREAM:Lerp(rgb(206, 200, 190), k % 2), M.Limestone)
		part(f, Vector3.new(4, 0.6, 5.6), cf * CFrame.new(0, -2.1, 0), GOLD, PLAIN)
		if k % 2 == 0 then lamp(part(f, Vector3.new(1.5, 1.5, 0.4), cf * CFrame.new(0, 0, -2.6) * ang(0, 0, math.pi / 4), rgb(110, 214, 236), M.Neon), 3, GLOW, rgb(110, 214, 236)) end
	end
	roof(f, mid * CFrame.new(0, R + 1.4, 0), 17, 10, 4, TEAL)
	for k = 0, 4 do part(f, Vector3.new(22 - k * 2.4, 1.2, 3), foot * CFrame.new(0, k * 1.1 - 1.4, k * 2.2 - 15), CREAM:Lerp(rgb(190, 180, 168), k % 2), M.Limestone) end
	part(f, Vector3.new(26, 4.6, 12), foot * CFrame.new(0, 0.6, 1), rgb(206, 196, 180), M.Limestone)
	for s = -1, 1, 2 do
		part(f, Vector3.new(2.4, 8, 2.4), foot * CFrame.new(s * 16, 4, -11), CREAM, M.Limestone)
		part(f, Vector3.new(3, 3, 3), foot * CFrame.new(s * 16, 9.4, -11), LAMP, M.Neon)
		part(f, Vector3.new(5, 1, 5), foot * CFrame.new(s * 16, 11.4, -11), TEAL, PLAIN)
	end
	-- The great pearl. A blow lights it up, and small ones circle it.
	local pearl = part(f, Vector3.one * 12, mid, PEARL, M.Neon, BALL); local small = {}
	for k = 1, 6 do small[k] = part(f, Vector3.one * 1.7, mid, if k % 2 == 0 then GLOW else WHITE, M.Neon, BALL) end
	Life.move(mid.Position, 26, function(t, put)
		local cf = mid * CFrame.new(0, math.sin(t * 0.7) * 1.4, 0); pearl.Size = Vector3.one * (12 + math.sin(t * 1.3) * 0.4 + Life.cheer * 5)
		put(pearl, cf)
		for k, p in small do local a = t * 0.8 + k * TAU / 6; put(p, cf * ang(0.4, 0, 0.3) * CFrame.new(math.cos(a) * 10.5, 0, math.sin(a) * 10.5)) end
	end)
	-- The lighthouse
	local tower = facing(o, KARST[1][1], 158, 25)
	for k = 0, 2 do
		local w = 10 - k * 1.7; part(f, Vector3.new(w, 7.4, w), tower * CFrame.new(0, k * 7.4 + 3, 0), if k == 1 then CORAL else CREAM, PLAIN)
		part(f, Vector3.new(w + 3, 0.8, w + 3), tower * CFrame.new(0, k * 7.4 + 6.9, 0), TEAL, PLAIN)
	end
	part(f, Vector3.new(5, 4.6, 5), tower * CFrame.new(0, 24.4, 0), LAMP, M.Neon)
	roof(f, tower * CFrame.new(0, 26.6, 0), 10, 9, 4, TEAL)
end

---------------------------------------------------------------- East: the town
local function town(f: Instance, o: Vector3, rng: Random)
	local places = {}
	for k = -8, 8 do
		local a = k * 0.077; part(f, Vector3.new(8, 0.8, 9), facing(o, a, 102, 2.6), rgb(186, 142, 98):Lerp(rgb(150, 110, 78), k % 2), M.WoodPlanks)
		part(f, Vector3.new(1, 12, 1), facing(o, a, 98.4, -2.4), WOOD, M.Wood)
		if k % 2 == 0 then part(f, Vector3.new(6.6, 1.7, 0.2), facing(o, a, 97.4, 1.5), if k % 4 == 0 then CORAL else SUN, PLAIN) end
		for row = 0, 1 do if row == 0 and math.abs(k) < 2 then continue end; if (k + row) % 2 == 0 or row == 0 then table.insert(places, facing(o, a + rng:NextNumber(-0.015, 0.015), 99.6 + row * 3.4, 3)) end end
	end
	for k = -2, 2 do if k ~= 0 then table.insert(places, facing(o, SOUTH + k * 0.045, 105, 2.4)) end end -- some on the islet of the gate
	People.crowd(f, places, rng, { CORAL, TEAL, SUN, WHITE, rgb(120, 190, 230), rgb(240, 140, 170) })
	People.drum(f, facing(o, 0, 100.6, 3), 6.5)
	hall(f, facing(o, 0, 130, 10), 24, 9, 14, 4)
	part(f, Vector3.new(28, 12, 18), facing(o, 0, 130, 3.4), rgb(206, 176, 140), M.Limestone)
	for k = 0, 6 do part(f, Vector3.new(12, 1.4, 2.4), facing(o, 0, 107 + k * 2.2, 3 + k * 1.05), CREAM:Lerp(rgb(190, 172, 150), k % 2), M.Limestone) end
	for row = 0, 2 do
		for i = -3, 3 do
			local a = (i + (row % 2) * 0.5) * (0.21 - row * 0.03)
			if math.abs(a) < 0.13 and row < 2 then continue end
			house(f, facing(o, a + rng:NextNumber(-0.02, 0.02), 114 + row * 18 + rng:NextNumber(-2, 2), 4 + row * 7), rng:NextNumber(11, 14), rng)
		end
	end
	-- Pennants from mast to mast over the jetty
	for s = -1, 1, 2 do
		for k = 0, 1 do
			local a, b = o + at(s * (0.12 + k * 0.27), 106, 21), o + at(s * (0.39 + k * 0.27), 106, 21)
			part(f, Vector3.new(0.7, 24, 0.7), CFrame.new(b - Vector3.new(0, 10, 0)), WHITE, PLAIN)
			if k == 0 then part(f, Vector3.new(0.7, 24, 0.7), CFrame.new(a - Vector3.new(0, 10, 0)), WHITE, PLAIN) end
			for j = 1, 9 do
				local p = a:Lerp(b, j / 10) - Vector3.new(0, math.sin(j / 10 * math.pi) * 3.4 + 0.7, 0)
				part(f, Vector3.new(1.3, 1.3, 0.15), CFrame.lookAt(p, p + (b - a):Cross(Vector3.yAxis)) * ang(0, 0, math.pi / 4), ({ CORAL, SUN, TEAL, WHITE })[j % 4 + 1], PLAIN)
			end
		end
	end
end

---------------------------------------------------------------- Near the ring
-- A palm whose crown nods and streams in the wind.
local function palm(f: Instance, p: Vector3, h: number, turn: number, rng: Random)
	local cf = CFrame.new(p) * ang(0, turn, 0)
	for _ = 1, 4 do cf *= ang(0.09, 0, 0); part(f, Vector3.new(h / 4 + 0.6, 1.3, 1.3), cf * CFrame.new(0, h / 8, 0) * ang(0, 0, math.pi / 2), rgb(168, 128, 92), M.Wood, TUBE); cf *= CFrame.new(0, h / 4, 0) end
	for k = 1, 3 do part(f, Vector3.one * 1.3, cf * CFrame.new(math.cos(k * 2.1) * 0.9, -0.5, math.sin(k * 2.1) * 0.9), rgb(140, 92, 56), PLAIN, BALL) end
	local green = rgb(72, 168, 84); local leaves = {}
	for k = 1, 6 do leaves[k] = { a = part(f, Vector3.new(2.1, 0.25, h * 0.32), cf, green, PLAIN), b = part(f, Vector3.new(1.5, 0.2, h * 0.28), cf, green:Lerp(SUN, 0.25), PLAIN), turn = k / 6 * TAU, droop = rng:NextNumber(-0.05, 0.15) } end
	Life.move(cf.Position, h * 0.7, function(t, put)
		local w = wind(t)
		for k, l in leaves do
			local leaf = cf * ang(w * 0.12, 0, w * 0.1) * ang(0, l.turn, 0) * ang(l.droop + math.sin(t * 2.3 + k * 1.3 + turn) * 0.09 * (0.6 + w), 0, 0)
			put(l.a, leaf * CFrame.new(0, 0.5, -h * 0.16))
			put(l.b, leaf * CFrame.new(0, 0.5, -h * 0.31) * ang(-0.5 + math.sin(t * 2.3 + k * 1.3 + turn - 0.8) * 0.16 * (0.6 + w), 0, 0) * CFrame.new(0, 0, -h * 0.13))
		end
	end)
end
-- Paper koi on a pole: they fill in a gust and sink when it dies.
local function kois(f: Instance, foot: CFrame, phase: number)
	part(f, Vector3.new(0.5, 20, 0.5), foot * CFrame.new(0, 10, 0), WHITE, PLAIN)
	part(f, Vector3.one * 1.5, foot * CFrame.new(0, 20.4, 0), GOLD, PLAIN, BALL)
	for i, c in { CORAL, TEAL } do
		local fish = { part(f, Vector3.new(2.2, 2.2, 1.2), foot, WHITE, PLAIN), part(f, Vector3.new(2, 2, 3), foot, c, PLAIN), part(f, Vector3.new(1.5, 1.6, 2.6), foot, c:Lerp(WHITE, 0.35), PLAIN), part(f, Vector3.new(0.4, 2.6, 2.2), foot, c, PLAIN) }
		local LONG = { 0.6, 1.5, 1.3, 1.1 }
		Life.move((foot * CFrame.new(0, 15, 0)).Position, 9, function(t, put)
			local w = math.min(1, wind(t)); local cf = foot * CFrame.new(0, 18.4 - (i - 1) * 4.6, 0) * ang(0, 1.1 + math.sin(t * 0.6 + phase) * 0.25, 0)
			for k, p in fish do
				cf *= ang((w - 1) * 0.42 + math.sin(t * 4 + phase + i - k) * 0.07, math.sin(t * 3.4 + phase + i * 2 - k * 0.9) * 0.2, 0) * CFrame.new(0, 0, LONG[k])
				put(p, cf)
				cf *= CFrame.new(0, 0, LONG[k])
			end
		end)
	end
end
-- Two dragon boats race round the ring, neck and neck, faster when the crowd roars.
local function race(f: Instance, o: Vector3)
	local way, last = 0, 0
	for i, c in { CORAL, TEAL } do
		local boat = model(f, 1, {
			{ 3, 1.6, 17, CFrame.new(0, 0.3, 0), c }, { 3.2, 0.4, 17.2, CFrame.new(0, 1.2, 0), GOLD }, { 2, 1.5, 4.4, CFrame.new(0, 1.6, -9.6) * ang(0.7, 0, 0), c },
			{ 2.3, 2, 3.2, CFrame.new(0, 4, -11.2), c }, { 1.7, 0.9, 2.2, CFrame.new(0, 3.5, -13.4), SUN }, { 0.5, 0.5, 2.6, CFrame.new(-0.7, 5.5, -10) * ang(0.6, 0, 0), GOLD },
			{ 0.5, 0.5, 2.6, CFrame.new(0.7, 5.5, -10) * ang(0.6, 0, 0), GOLD }, { 1.4, 1.2, 5, CFrame.new(0, 2, 9.8) * ang(-0.8, 0, 0), c }, { 0.4, 2.6, 2.6, CFrame.new(0, 4.6, 11.6) * ang(-0.4, 0, 0), SUN },
		})
		local crew = {}
		for k = 1, 4 do crew[k] = { body = part(f, Vector3.new(1.8, 2.2, 1.1), CFrame.new(o), if i == 1 then WHITE else SUN, PLAIN), head = part(f, Vector3.new(1.1, 1.1, 1.1), CFrame.new(o), rgb(206, 150, 108), PLAIN), oar = part(f, Vector3.new(0.4, 5, 0.7), CFrame.new(o), WOOD, PLAIN) } end
		local r = 86 + i * 4
		Life.move(o, r + 14, function(t, put)
			if i == 1 then way += math.clamp(t - last, 0, 0.2) * (12 + Life.cheer * 9); last = t end
			local s = way + math.sin(t * 0.21 + i * 2.6) * 9
			local a = -s / 90; local pull = math.sin(t * 4.2 + i)
			local cf = CFrame.new(o + at(a, r, -1 + pull * 0.12)) * ang(0, -a, 0) * ang(pull * 0.025, 0, 0)
			for _, p in boat do put(p.p, cf * p.cf) end
			for k, m in crew do
				local side = if k % 2 == 0 then 1 else -1; local seat = cf * CFrame.new(side * 0.5, 1.6, k * 3 - 7.8) * ang(-0.25 - pull * 0.3, 0, 0)
				put(m.body, seat * CFrame.new(0, 1, 0)); put(m.head, seat * CFrame.new(0, 2.7, 0))
				put(m.oar, cf * CFrame.new(side * 2, 1.7, k * 3 - 8.4) * ang(0.7 * pull, 0, side * 0.5))
			end
		end)
	end
end
-- Gulls circle over the lagoon, fish leap from it.
local function animals(f: Instance, o: Vector3, rng: Random)
	for i = 1, Quality.n(8) do
		local body = part(f, Vector3.new(0.9, 0.8, 2.6), CFrame.new(o), WHITE, PLAIN)
		local wings = { part(f, Vector3.new(3.2, 0.2, 1.2), CFrame.new(o), WHITE, PLAIN), part(f, Vector3.new(3.2, 0.2, 1.2), CFrame.new(o), rgb(214, 224, 232), PLAIN) }
		local mid, wide, high, pace = at(i * 2.4, rng:NextNumber(84, 104)), rng:NextNumber(12, 22), rng:NextNumber(16, 27), rng:NextNumber(0.32, 0.5)
		Life.move(o + mid + Vector3.new(0, high, 0), wide + 4, function(t, put)
			local a = t * pace + i * 1.7
			local cf = CFrame.new(o + mid + at(a, wide, high + math.sin(t * 0.6 + i) * 3)) * ang(0, math.pi - a, 0) * ang(0, 0, 0.3)
			local flap = if math.sin(t * 0.7 + i * 2) > 0 then math.sin(t * 9 + i) * 0.55 else 0.12 -- beats its wings, then glides
			put(body, cf)
			for s, w in wings do local side = if s == 1 then -1 else 1; put(w, cf * ang(0, 0, side * flap) * CFrame.new(side * 1.8, 0, 0)) end
		end)
	end
	for i = 1, Quality.n(7) do
		local fish, tail = part(f, Vector3.new(0.8, 1.3, 2.6), CFrame.new(o - Vector3.new(0, 30, 0)), if i % 2 == 0 then SUN else CORAL, PLAIN), part(f, Vector3.new(0.3, 1.5, 0.9), CFrame.new(o - Vector3.new(0, 30, 0)), WHITE, PLAIN)
		local every, wet, out = rng:NextNumber(5, 9), rng:NextNumber(0, 6), false
		Life.move(o, 90, function(t, put)
			local n, k = (t + wet) // every, (t + wet) % every
			if k > 1.7 then
				if out then out = false; for _, p in { fish, tail } do put(p, CFrame.new(o - Vector3.new(0, 30, 0))) end end
				return
			end
			out = true
			local a = i * TAU / 7 + math.sin(n * 7.3 + i) * 0.4 -- each time from another spot
			local v = 15 - 18 * k
			local cf = facing(o, a, 80 + n * 3 % 5, -2.5 + 15 * k - 9 * k * k) * ang(0, math.pi / 2, 0) * CFrame.new(0, 0, 4 - k * 5) * ang(math.atan2(v, 9), 0, 0)
			put(fish, cf); put(tail, cf * CFrame.new(0, 0, 1.6) * ang(0, math.sin(t * 20) * 0.4, 0))
		end)
	end
end
-- Eight giant clams on the rim. They open for a good blow and show their pearl.
local function clams(f: Instance, o: Vector3)
	local lids = {}
	for i = 1, 8 do
		local cf = facing(o, (i - 0.5) * TAU / 8, 66.5, 0); part(f, Vector3.new(5, 2.4, 4), cf * CFrame.new(0, 0.4, 0), CREAM, M.Limestone)
		for k = -1, 1 do part(f, Vector3.new(1.7, 0.9, 3.4 - math.abs(k) * 0.7), cf * CFrame.new(k * 1.6, 2, 0) * ang(0.1, 0, k * 0.2), rgb(238, 146, 160), PLAIN) end
		part(f, Vector3.one * 1.8, cf * CFrame.new(0, 2.8, -0.2), PEARL, M.Neon, BALL)
		for k = -1, 1 do table.insert(lids, { p = part(f, Vector3.new(1.8, 0.7, 3.6 - math.abs(k) * 0.7), cf, rgb(250, 176, 170):Lerp(WHITE, math.abs(k) * 0.3), PLAIN), cf = cf * CFrame.new(0, 2.4, 1.7), x = k * 1.6, i = i }) end
	end
	Life.move(o, 72, function(t, put)
		for _, l in lids do
			local open = 0.42 + math.max(0, math.sin(t * 0.5 + l.i * 2)) * 0.25 + math.min(1, Life.cheer * 1.5) * 0.7
			put(l.p, l.cf * ang(open, 0, 0) * CFrame.new(l.x, 0.4, -1.7) * ang(0, 0, l.x * -0.13))
		end
	end)
end

---------------------------------------------------------------- Weather and events
-- Water jets in the lagoon, one after another right round the ring (nearer where the jetty stands): twice at a
-- knockout, five times at the end.
local function jets(f: Instance, o: Vector3)
	local DOWN = o - Vector3.new(0, 40, 0)
	local list, foam, shot, times = {}, {}, -100, 1
	for i = 1, 10 do list[i] = { mid = CFrame.new(o + at(i * TAU / 10 - 0.11, if i % 9 < 2 then 86 else 97, -1)), wide = part(f, Vector3.new(11, 4, 4), CFrame.new(DOWN), rgb(56, 118, 140), M.Neon, TUBE), tall = part(f, Vector3.new(24, 2.2, 2.2), CFrame.new(DOWN), rgb(104, 146, 162), M.Neon, TUBE), last = -1 } end
	for i = 1, 3 do
		foam[i] = smoke(unseen(f, Vector3.new(3, 1, 3), CFrame.new(DOWN)), "smoke_main.dds", WHITE, rgb(190, 238, 250), 9, 0, 1.6, 17, 0.2, 0.15)
		foam[i].SpreadAngle, foam[i].Acceleration = Vector2.new(50, 50), Vector3.new(0, -22, 0)
	end
	Life.on("ko", function() shot, times = -1, 2 end)
	Life.on("end", function() shot, times = -1, 5 end)
	Life.move(o, 1000, function(t, put)
		if shot == -1 then shot = t end
		if t - shot > times * 1.5 + 4 then return end
		for i, j in list do
			local k = t - shot - i * 0.15
			local n = math.clamp(k // 1.5, 0, times - 1)
			k -= n * 1.5
			local up = if k > 0 and k < 1.4 then math.sin(k / 1.4 * math.pi) ^ 0.6 else 0
			put(j.wide, j.mid * CFrame.new(0, up * 13 - 14, 0) * ang(0, 0, math.pi / 2)); put(j.tall, j.mid * CFrame.new(0, up * 26 - 20, 0) * ang(0, 0, math.pi / 2))
			if up > 0.7 and j.last ~= shot + n then
				j.last = shot + n
				local e = foam[i % 3 + 1]; -- its spray leaves from the top
				(e.Parent :: Part).CFrame = j.mid * CFrame.new(0, 17, 0)
				e:Emit(Quality.n(9))
			end
		end
	end)
end
local function sky(f: Instance, o: Vector3, now: { Scene.Light }, later: { [number]: Scene.Light }, rainbow: () -> ())
	local rng, drops, DOWN = Random.new(5), {}, o - Vector3.new(0, 50, 0)
	for i = 1, Quality.n(36) do
		drops[i] = { p = part(f, Vector3.new(0.13, 7, 0.13), CFrame.new(DOWN), rgb(196, 220, 236), M.Neon), at = at(rng:NextNumber(0, TAU), math.sqrt(rng:NextNumber()) * 84), from = rng:NextNumber(), pace = rng:NextNumber(1.4, 1.8) }
		drops[i].p.Transparency = 0.45
	end
	-- At dusk sparks of light rise from the lagoon.
	local motes = smoke(unseen(f, Vector3.new(190, 1, 190), CFrame.new(o - Vector3.new(0, 0.6, 0))), "sparkles_main.dds", GLOW, rgb(120, 170, 255), 1.1, 0, 6, 2.4, 1, 0.1)
	local falling = true
	local began, held, done, first = -1, 0, false, {} :: { [string]: any }
	local function relight(level: number)
		for _, l in lamps do l.p.Color = if level >= l.from then l.on else l.off end
		motes.Rate = if level == 4 then 16 elseif level == 3 then 6 else 0
		weather.dark = level == 4
		rainbow()
	end
	Life.on("round", function(info)
		local r = math.min(info.round or 1, 3)
		if r == weather.round and began ~= -1 then return end -- rounds after the third stay at dusk
		weather.round, weather.rain, began, done = r, if r == 2 then 1 else 0, 0, false
		relight(r)
	end)
	Life.on("ult", function() held = -1 end)
	Life.move(o, 1000, function(t, put)
		if began <= 0 then began, first = t, table.clone(now[weather.round]) :: any end
		if held == -1 then held = t + 9 end -- the sky belongs to the great move for a while
		-- The shower passes, the evening sinks: this round's light turns slowly into the later one.
		local to, k = later[weather.round], t - began - (if weather.round == 2 then RAIN else 26)
		if to and k > 0 and t > held and not done then
			local light, u = now[weather.round] :: any, smooth(0, if weather.round == 2 then 5 else 12, k)
			for name, v in to :: any do light[name] = if type(v) == "number" then first[name] + (v - first[name]) * u else first[name]:Lerp(v, u) end
			Scene.hour(light)
			done = u >= 1
			if done and weather.round == 3 then relight(4) end
		end
		-- The drops go below the ground once, when the shower is over or its round ends before it.
		local wet = weather.rain ~= 0 and k <= 0
		if not wet and not falling then return end
		falling = wet
		if weather.rain ~= 0 and not wet then weather.rain = 0; rainbow() end
		for _, d in drops do local y = 44 * (1 - (d.from + t * d.pace) % 1); put(d.p, if not wet then CFrame.new(DOWN) else CFrame.new(o + d.at + Vector3.new(-y * 0.22, y, 0)) * ang(0, 0, 0.22)) end
	end)
end

---------------------------------------------------------------- All of it
return function(o: Vector3, f: Instance): Vector3?
	local now, later = hours()
	Scene.light(now[1])
	workspace.Terrain.WaterColor = rgb(18, 138, 164)
	Life.begin()
	Life.hours(now)
	table.clear(lamps)
	weather.rain, weather.round, weather.dark = 0, 1, false
	local rng = Random.new(8)
	Kit.paint(o, f, { from = 60, side = 120, depth = 24, height = height, top = top, water = function() return true end })
	Kit.rim(f, o, 62.5, rgb(226, 216, 196), M.Limestone, function() return rgb(80, 214, 236) end)
	-- Trees crowd on the tops of the rocks and along the cliff.
	local function bush(p: Vector3) Kit.add("ball", o + p + Vector3.new(0, height(p.X, p.Z, p.Magnitude) + 1, 0), rng:NextNumber(4, 7.5), M.LeafyGrass) end
	for i, k in KARST do if i > 1 then for j = 1, 5 do bush(at(k[1], k[2]) + at(j * TAU / 5 + i, k[4] * rng:NextNumber(0.3, 0.62))) end end end
	for j = -9, 9 do if math.abs(j) > 2 then bush(Vector3.new(j * 9.4, 0, -157 + (j / 9) ^ 2 * 20)) end end
	local rainbow = temple(f, o)
	whale(f, o); junks(f, o); moon(f, o); town(f, o, rng)
	for i, a in ISLES do
		for s = -1, 1, 2 do local p = at(a + s * 0.05, 77 + s * 2); palm(f, o + p + Vector3.new(0, height(p.X, p.Z, p.Magnitude) - 0.8, 0), rng:NextNumber(15, 20), rng:NextNumber(0, TAU), rng) end
		kois(f, facing(o, a + 0.17, 98, -3), i)
	end
	for s = -1, 1, 2 do kois(f, facing(o, s * 0.72, 98, 0), s) end
	-- Coral and rocks in the shallows
	for i = 1, 26 do
		local a = i / 26 * TAU + rng:NextNumber(-0.08, 0.08)
		local p, s = o + at(a, rng:NextNumber(70, 77), -1.4), rng:NextNumber(1.4, 3)
		part(f, Vector3.new(s * 1.3, s, s), CFrame.new(p) * ang(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 3), 0), if i % 3 == 0 then rgb(150, 142, 134) elseif i % 3 == 1 then rgb(246, 130, 140) else rgb(255, 170, 90), PLAIN)
		if i % 3 > 0 then part(f, Vector3.new(s * 0.5, s * 1.5, s * 0.5), CFrame.new(p + Vector3.new(0, s * 0.6, 0)) * ang(0.3, a, 0.3), rgb(250, 150, 170), PLAIN) end
	end
	-- Floats along the course; at dusk they light up
	for i = 1, 28 do
		local a = i / 28 * TAU
		lamp(part(f, Vector3.one * 2.4, CFrame.new(o + at(a, 84, -0.7)), if i % 2 == 0 then CORAL else WHITE, M.Neon, BALL), 4, if i % 2 == 0 then GLOW else LAMP, if i % 2 == 0 then CORAL else WHITE)
	end
	clams(f, o); race(f, o); animals(f, o, rng); jets(f, o)
	sky(f, o, now, later, rainbow)
	return o + at(NORTH, 126, 10)
end
