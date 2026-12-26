--!strict
-- Chapter 5: the library, sunk by the sea and kept dry by a dome of glass. The walls, doors and the shelves
-- one can walk round are the chapter's solids.
local SPINES = { Color3.fromRGB(150, 58, 48), Color3.fromRGB(44, 98, 130), Color3.fromRGB(196, 158, 84), Color3.fromRGB(74, 104, 78), Color3.fromRGB(108, 76, 118) }
local WEED, LIGHT = Color3.fromRGB(46, 108, 84), Color3.fromRGB(255, 220, 160)
-- A row of books `long` studs long, its middle at x, z; the shelf faces `turn`.
local function books(k: any, x: number, y: number, z: number, long: number, turn: number, seed: number)
	local a = math.rad(turn)
	local at = -long / 2
	local i = seed
	while at < long / 2 - 0.8 do
		local w = math.min(1.6 + (i * 7) % 4 * 0.7, long / 2 - at)
		if i % 6 ~= 5 then k:block("cloth", x + math.cos(a) * (at + w / 2), y + 1.9 + (i * 3) % 3 * 0.25, z - math.sin(a) * (at + w / 2), w - 0.15, 1.9 + (i * 3) % 3 * 0.25, 1.2, { turn = turn, color = SPINES[i % 5 + 1], solid = false }) end
		at += w; i += 1
	end
end
return function(k: any, chapter: any)
	k:court("stone", 74)
	-- Outer walls lined with shelves up to a gallery.
	for _, side in { 0, 90, 180, 270 } do
		local a = math.rad(side)
		local fx, fz = math.sin(a), math.cos(a)
		local function put(look: string, along: number, out: number, top: number, w: number, h: number, d: number, more: any?)
			local o: any = { turn = side, solid = false }
			for key, v in more or {} do o[key] = v end
			k:block(look, fx * out + fz * along, top, fz * out - fx * along, w, h, d, o)
		end
		put("marble", 0, 65, 44, 136, 44, 6); put("tile", 0, 61.4, 19.6, 124, 1.2, 5); put("gold", 0, 58.9, 20.4, 124, 0.5, 0.5); put("gold", 0, 58.9, 23, 124, 0.4, 0.4)
		for i = -4, 4 do
			local x = i * 13.6
			k:pillar("stone", fx * 59.6 + fz * x, 0, fz * 59.6 - fx * x, 2, 43, { solid = false })
			if i < 4 then
				local mid = x + 6.8
				put("dark", mid, 61.4, 18, 11.4, 18, 2.4)
				for s = 0, 2 do put("wood", mid, 60.2, 4.4 + s * 4.6, 11.2, 0.4, 1.4); books(k, fx * 59.9 + fz * mid, 4.4 + s * 4.6, fz * 59.9 - fx * mid, 10.6, side, i * 3 + s * 2 + side // 30 + 20) end
				-- tall windows on the sea, over the gallery
				put("crystal", mid, 61.8, 39, 5, 13, 0.4, { color = Color3.fromRGB(86, 176, 208), clear = 0.35 }); put("gold", mid, 61.5, 33, 5.4, 0.4, 0.5); put("gold", mid, 61.5, 39.4, 6, 0.8, 0.8); put("gold", mid, 61.5, 39, 0.4, 13, 0.5)
			end
		end
	end
	-- The dome: ribs of brass and panes with the dark sea behind.
	for r = 0, 11 do
		local a = r / 12 * math.pi * 2
		for i = 0, 3 do
			local lo, hi = math.rad(i * 22.5), math.rad((i + 1) * 22.5)
			local r1, r2 = math.cos(lo) * 84, math.cos(hi) * 84
			local y1, y2 = 40 + math.sin(lo) * 44, 40 + math.sin(hi) * 44
			local long, lean = math.sqrt((r1 - r2) ^ 2 + (y2 - y1) ^ 2), math.deg(math.atan2(r1 - r2, y2 - y1))
			local rm, ym = (r1 + r2) / 2, (y1 + y2) / 2
			k:block("gold", math.sin(a) * rm, ym + long / 2, math.cos(a) * rm, 1.6, long + 1, 1.6, { turn = math.deg(a), tilt = 0, solid = false }).CFrame = CFrame.new(k.origin + Vector3.new(math.sin(a) * rm, ym, math.cos(a) * rm)) * CFrame.Angles(0, a, 0) * CFrame.Angles(-math.rad(lean), 0, 0)
		end
	end
	k:pillar("gold", 0, 82, 0, 16, 2, { solid = false })
	-- A great lamp under the dome, and lamps along the cross of walls.
	k:pillar("gold", 0, 44, 0, 1, 38, { solid = false }); k:pillar("gold", 0, 40, 0, 14, 1.4, { solid = false }); k:around(8, 6.4, function(x, z) k:lamp(x, 41, z, LIGHT, 40) end)
	for _, s in chapter.solids do
		if s.look == "marble" and not s.id then
			k:block("tile", s.x, 17.4, s.z, s.w + 1.4, 1.4, s.d + 1.4, { solid = false }); k:block("gold", s.x, 3.2, s.z, s.w + 0.3, 0.5, s.d + 0.3, { solid = false })
		elseif s.id then -- the doors' frames
			local wide = s.w > s.d
			for _, e in { -1, 1 } do k:block("gold", s.x + (if wide then e * 6.2 else 0), 14, s.z + (if wide then 0 else e * 6.2), if wide then 0.8 else 4, 14, if wide then 4 else 0.8, { solid = false }) end
			k:block("marble", s.x, 16.4, s.z, if wide then 14 else 3.6, 2.6, if wide then 3.6 else 14, { solid = false }); k:block("glow", s.x, 15.6, s.z, if wide then 3 else 4, 1, if wide then 4 else 3, { solid = false, color = Color3.fromRGB(255, 200, 110) })
		elseif s.look == "dark" then -- books on both sides of the free shelves
			local a = math.rad(s.turn or 0)
			for _, e in { -1, 1 } do
				for row = 0, 2 do books(k, s.x + math.sin(a) * e * 1.3, 0.6 + row * 3.5, s.z + math.cos(a) * e * 1.3, s.w - 1, s.turn or 0, row * 3 + math.floor(s.w) + e + 5) end
			end
			k:block("wood", s.x, 11.8, s.z, s.w + 1, 0.8, 4, { turn = s.turn, solid = false })
		elseif s.look == "wood" then -- open books and a lamp on the reading tables
			k:block("marble", s.x - 2, 1.5, s.z, 2.4, 0.3, 1.8, { turn = 12, solid = false }); k:lamp(s.x + 3.6, 1.1, s.z + 1.6, LIGHT, 22)
		end
	end
	-- Rugs: one colour for each room, so nobody gets lost.
	for i, p in { { 30, 32 }, { 30, -32 }, { -30, 32 } } do
		k:block("cloth", p[1], 0.14, p[2], 34, 0.16, 30, { solid = false, color = ({ Color3.fromRGB(116, 44, 46), Color3.fromRGB(40, 82, 116), Color3.fromRGB(58, 92, 70) })[i] }); k:block("gold", p[1], 0.1, p[2], 37, 0.16, 33, { solid = false })
	end
	-- What the sea did: fallen books, weed on the walls, a leak in the third room.
	for i = 0, 25 do
		local x, z = ((i * 41) % 104) - 52, ((i * 67) % 104) - 52
		if math.abs(x) > 4 and math.abs(z) > 4 and not (x < 0 and z < 0) then k:block("cloth", x, 0.7, z, 1.9, 0.5, 1.4, { turn = i * 47, color = SPINES[i % 5 + 1], solid = false }); k:block("marble", x, 0.55, z, 1.7, 0.3, 1.5, { turn = i * 47, solid = false }) end
	end
	for i = 0, 11 do
		local along = -52 + i * 4.2
		k:block("grass", along, 14 - (i * 5) % 5, -58.2, 1.4, 12 - (i * 5) % 5, 0.5, { roll = (i % 3) * 5 - 5, color = WEED, solid = false }); k:block("grass", -58.2, 13 - (i * 3) % 6, along, 0.5, 11 - (i * 3) % 6, 1.4, { tilt = (i % 3) * 5 - 5, color = WEED, solid = false })
	end
	k:block("water", -56, 40, -56, 3, 39.5, 3, { turn = 45, color = Color3.fromRGB(120, 196, 226), clear = 0.4, solid = false }); k:pillar("snow", -56, 0.7, -56, 8, 0.4, { solid = false, clear = 0.4 })
end
