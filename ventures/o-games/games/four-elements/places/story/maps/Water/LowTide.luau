--!strict
-- Chapter 1: the beach below Tidewatch at low tide. The sandbar in the middle is made of the chapter's solids;
-- around it lie wet sand, wrecked boats and tide pools, and the temple on its rock out in the bay.
local WET, SEA, FOAM = Color3.fromRGB(164, 146, 112), Color3.fromRGB(38, 116, 158), Color3.fromRGB(226, 240, 240)
local function boat(k: any, x: number, y: number, z: number, turn: number, roll: number, long: number)
	local a = math.rad(turn)
	local function put(look: string, ahead: number, side: number, top: number, w: number, h: number, d: number, more: any?)
		local o: any = { turn = turn, roll = roll, solid = false }
		for key, v in more or {} do o[key] = v end
		k:block(look, x + math.cos(a) * side + math.sin(a) * ahead, y + top, z - math.sin(a) * side + math.cos(a) * ahead, w, h, d, o)
	end
	put("dark", 0, 0, 1.4, 6, 1.4, long)
	for _, s in { -1, 1 } do put("wood", 0, 3.2 * s, 4, 0.7, 3.4, long, { roll = roll - 14 * s }) end
	put("wood", long / 2 + 1.6, 0, 4.4, 4.4, 4.4, 3.6, { tilt = 24 }); put("wood", -long / 2 - 0.4, 0, 4, 6, 3.6, 0.8)
	for i = -1, 1 do put("dark", i * long * 0.28, 0, 3.4, 6.4, 0.5, 1.3) end
end
return function(k: any, _chapter: any)
	-- The seabed runs on under the water; the sea begins a little way out and meets the sky.
	k:court("sand", 190)
	for i, r in { 96, 104, 116 } do
		k:around(20, r, function(x, z, turn, n)
			if z > 52 then return end
			k:block("sand", x, 0.25 - i * 0.05 + (n % 3) * 0.05, z, r * 0.34, 0.6, 15, { turn = turn, color = WET, solid = false })
		end)
	end
	for _, s in { -1, 1 } do k:block("water", s * 235, 0.7, -40, 270, 1, 420, { color = SEA, solid = false }) end
	k:block("water", 0, 0.7, -262, 200, 1, 290, { color = SEA, solid = false })
	-- Lines of foam where the waves turn.
	for i = 0, 15 do
		local s = if i % 2 == 0 then -1 else 1
		k:block("snow", s * (103 + (i % 5) * 9), 1, -140 + i * 17, 1.4, 0.4, 22 + (i % 3) * 8, { turn = s * ((i % 4) * 5 - 8), color = FOAM, solid = false, clear = 0.25 })
		k:block("snow", -84 + i * 11.5, 1, -122 - (i % 4) * 11, 18, 0.4, 1.4, { turn = (i % 5) * 4 - 8, color = FOAM, solid = false, clear = 0.25 })
	end
	-- Rocks at the edge of the arena, with pools and weed between them.
	k:around(26, 66, function(x, z, turn, i)
		if z > 50 and math.abs(x) < 30 then return end
		local h = 3 + (i * 7) % 5
		k:block("rock", x, h, z, 9 + (i % 3) * 3, h + 3, 8, { turn = turn + i * 23, tilt = (i % 5) * 3 - 6, solid = false })
		if i % 2 == 0 then k:block("slate", x * 1.08, h * 1.7, z * 1.08, 7, h * 1.7 + 3, 6, { turn = turn - i * 31, roll = (i % 4) * 4 - 6, solid = false }) end
		if i % 3 == 0 then k:block("grass", x * 0.965, h + 0.4, z * 0.965, 6, 0.6, 5, { turn = turn + i * 23, solid = false, color = Color3.fromRGB(64, 112, 82) }) end
	end)
	for i, p in { { -78, 34, 8 }, { 80, 18, 10 }, { -84, -22, 11 }, { 78, -46, 9 }, { 40, 82, 8 } } do
		k:pillar("water", p[1], -0.3, p[2], p[3] * 2, 0.7, { solid = false, color = Color3.fromRGB(62, 150, 176) })
		for n = 0, 5 do local a = n * 1.05 + i; k:block("rock", p[1] + math.sin(a) * (p[3] + 1), 1.4 + n % 2, p[2] + math.cos(a) * (p[3] + 1), 5, 3, 4, { turn = n * 50 + i * 20, solid = false }) end
	end
	boat(k, -76, 0, 6, 24, 16, 20); boat(k, 82, 0, -10, -38, -20, 24); boat(k, 70, 0, 62, 100, 12, 18)
	-- Mooring posts of the old jetty, and what is left of its planks.
	for i = 0, 6 do
		for _, s in { -1, 1 } do k:pillar("dark", s * 5, -1, -66 - i * 9, 1.6, 7.6 - (i * 5) % 3, { solid = false }) end
		if i ~= 2 and i ~= 5 then k:block("wood", 0, 5.6, -66 - i * 9, 12, 0.6, 8.4, { turn = (i % 3) * 3 - 3, tilt = if i == 3 then 8 else 0, solid = false }) end
	end
	for _, s in { -1, 1 } do k:pillar("dark", s * 6, -1, -64, 1.8, 13, { solid = false }); k:lamp(s * 6, 12, -64) end
	-- Tidewatch, far out: a rock, a round wall and tiers of blue roofs over a gate the sea has reached.
	local tx, tz = 0, -262
	k:peak("rock", tx - 50, -6, tz - 40, 80, 58); k:peak("rock", tx + 58, -6, tz - 30, 74, 46); k:peak("slate", tx, -6, tz - 66, 120, 84)
	k:pillar("stone", tx, -2, tz, 96, 18, { solid = false })
	k:pillar("marble", tx, 16, tz, 90, 2, { solid = false })
	local up = 18
	for i, w in { 58, 44, 30 } do
		k:block("marble", tx, up + 16, tz, w, 16, w * 0.8, { solid = false })
		for _, s in { -1, 1 } do k:pillar("stone", tx + s * w * 0.42, up, tz + w * 0.42, 3.4, 16, { solid = false }) end
		for n = -1, 1 do k:block("glow", tx + n * w * 0.24, up + 11, tz + w * 0.4 + 0.3, w * 0.1, 7, 0.6, { solid = false }) end
		k:block("tile", tx, up + 18.4, tz, w * 1.34, 2.4, w * 1.14, { solid = false }); k:block("tile", tx, up + 21, tz, w * 1.04, 2.8, w * 0.86, { solid = false })
		up += 20 - i
	end
	k:pillar("gold", tx, up + 2, tz, 2, 13, { solid = false }); k:ball("glow", tx, up + 14, tz, 5, { solid = false, color = Color3.fromRGB(150, 226, 255) })
	k:block("hush", tx, 14, tz + 47, 17, 16, 6, { solid = false })
	for _, s in { -1, 1 } do
		k:pillar("marble", tx + s * 11, -2, tz + 49, 4, 22, { solid = false })
		k:pillar("stone", tx + s * 62, -4, tz + 24, 14, 38, { solid = false }); k:block("tile", tx + s * 62, 38, tz + 24, 20, 3, 20, { solid = false, turn = 45 }); k:block("tile", tx + s * 62, 42, tz + 24, 12, 4, 12, { solid = false, turn = 45 })
		k:ball("glow", tx + s * 62, 28, tz + 31, 3.4, { solid = false })
	end
	-- Dunes and the path behind the start.
	for i = -4, 4 do
		k:block("sand", i * 30, 5 + math.abs(i) * 2.4, 128 + (i % 2) * 12, 44, 20, 42, { turn = i * 11, tilt = -9, solid = false })
		for n = 0, 2 do k:block("grass", i * 30 + n * 6 - 6, 9 + math.abs(i) * 2.4, 114 + n * 5, 1.2, 5, 1.2, { roll = n * 14 - 14, tilt = 10, solid = false }) end
	end
end
