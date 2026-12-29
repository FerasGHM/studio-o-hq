--!strict
-- Chapter 2: the great court of the fountain. Three basins, three sluice wheels, and a gate in each wall the
-- water comes through. The rafts, galleries and the aqueduct are the chapter's solids.
local WAVE = Color3.fromRGB(70, 150, 190)
return function(k: any, _chapter: any)
	k:court("stone", 96, 57)
	-- Walls of the court: a plinth, pillars, a frieze of blue tiles and a wide roof edge.
	for _, side in { 0, 90, 180, 270 } do
		local a = math.rad(side)
		local fx, fz = math.sin(a), math.cos(a) -- outward
		local function put(look: string, along: number, out: number, top: number, w: number, h: number, d: number, more: any?)
			local o: any = { turn = side, solid = false }
			for key, v in more or {} do o[key] = v end
			k:block(look, fx * out + fz * along, top, fz * out - fx * along, w, h, d, o)
		end
		put("marble", 0, 66, 30, 140, 30, 8); put("stone", 0, 62.4, 4, 132, 4, 3)
		put("tile", 0, 61.8, 24.5, 132, 3, 0.8); put("gold", 0, 61.7, 26.4, 132, 0.6, 0.8); put("gold", 0, 61.7, 21.4, 132, 0.6, 0.8)
		put("tile", 0, 63, 33.4, 144, 3.4, 18, { tilt = 0 }); put("tile", 0, 66, 36.4, 140, 3, 11)
		for i = -5, 5 do
			local x = i * 11.6
			k:pillar("stone", fx * 60.4 + fz * x, 0, fz * 60.4 - fx * x, 2.6, 30, { solid = false })
			if i < 5 then
				local mid = x + 5.8
				if i % 2 == 0 then
					-- a wave cut in the wall
					for n = -1, 1 do put("shell", mid + n * 2.6, 61.8, 15 + (n % 2) * 1.4, 2.4, 1.2, 0.6, { roll = n * 26, color = WAVE }) end
					put("shell", mid, 61.8, 11.6, 6.6, 0.8, 0.6, { color = WAVE })
				else
					put("cloth", mid, 61.6, 20, 4.2, 12, 0.3, { color = Color3.fromRGB(38, 92, 134) }); put("gold", mid, 61.4, 15.5, 1.8, 1.8, 0.3, { roll = 45 })
				end
			end
		end
		-- Bubbling mouths of bronze, dry since the Hush.
		if side ~= 180 then
			for _, s in { -1, 1 } do
				put("gold", s * 29, 60.6, 9, 6, 6, 2); put("hush", s * 29, 59.6, 7.6, 3.2, 2.4, 0.6); put("gold", s * 29, 59.4, 12, 2, 2.6, 2, { roll = 45 })
			end
		end
	end
	-- Rims between the basins: thin lines in the floor, so nobody trips.
	for _, x in { -18, 18 } do k:block("tile", x, 0.12, 5, 1.6, 0.3, 78, { solid = false }) end
	for _, z in { -16, 44 } do for _, s in { -1, 1 } do k:block("tile", s * 37, 0.12, z, 38, 0.3, 1.6, { solid = false }) end end
	k:block("tile", 0, 0.12, 34, 36, 0.3, 1.6, { solid = false }); k:block("tile", 0, 0.12, -34, 36, 0.3, 1.6, { solid = false })
	-- Dried weed and cracks on the floor of the basins.
	for i = 0, 25 do
		local x, z = ((i * 37) % 100) - 50, ((i * 53) % 74) - 26
		if math.abs(x) > 14 or math.abs(z) > 14 then k:block(if i % 3 == 0 then "grass" else "slate", x, 0.1, z, 2 + i % 4, 0.24, 1 + i % 3, { turn = i * 31, solid = false, color = if i % 3 == 0 then Color3.fromRGB(96, 116, 74) else nil }) end
	end
	-- The fountain itself: a heron of marble on three dry bowls.
	k:pillar("marble", 0, 2.4, 0, 9, 1.4); k:pillar("stone", 0, 3.8, 0, 3.4, 4.6); k:pillar("marble", 0, 8, 0, 10, 1.2, { solid = false }); k:pillar("tile", 0, 9.1, 0, 8.6, 0.3, { solid = false })
	k:pillar("stone", 0, 9, 0, 2, 3.4, { solid = false }); k:pillar("marble", 0, 12.2, 0, 5.6, 0.9, { solid = false })
	for _, s in { -1, 1 } do k:block("marble", s * 0.5, 17.4, 0, 0.35, 4.4, 0.35, { solid = false }); k:block("marble", s * 1.5, 21, 0.8, 0.5, 2.6, 5.4, { solid = false, tilt = 14, roll = s * 12 }) end
	k:block("marble", 0, 20.6, 0, 2.6, 3.2, 4.8, { solid = false, tilt = -14 }); k:block("marble", 0, 25, -2.6, 0.9, 5.2, 0.9, { solid = false, tilt = -12 }); k:block("marble", 0, 26.4, -3.2, 1.3, 1.4, 2, { solid = false }); k:block("gold", 0, 26, -5.4, 0.5, 0.5, 3, { solid = false }); k:block("tile", 0, 27.4, -1.6, 0.4, 0.5, 3.4, { solid = false, tilt = 20 })
	-- The head of the fountain on the north wall, and the pipes from the wheels.
	for _, s in { -1, 1 } do k:pillar("marble", s * 10, 20, -50, 2.4, 14, { solid = false }); k:lamp(s * 10, 34, -50, Color3.fromRGB(150, 226, 255)) end
	k:block("marble", 0, 36, -51, 26, 2.4, 4, { solid = false }); k:block("tile", 0, 38.6, -51, 31, 2.6, 9, { solid = false })
	k:block("gold", 0, 8, -37.6, 7, 6, 1.4, { solid = false }); k:block("hush", 0, 6.6, -36.8, 4, 2.6, 0.5, { solid = false }) -- the mouth over the middle basin
	for _, s in { -1, 1 } do
		k:block("gold", s * 57.4, 3, 14, 1.4, 1.4, 66, { solid = false }); k:pillar("gold", s * 57.4, 2, -20, 2, 13, { solid = false })
		-- Trees in pots and lamps by the gate.
		k:pillar("tile", s * 22, 0, 53, 5, 3, { solid = false }); k:pillar("dark", s * 22, 3, 53, 1, 6, { solid = false }); k:ball("grass", s * 22, 7, 53, 7, { solid = false }); k:ball("grass", s * 24, 11, 53, 5, { solid = false })
		k:pillar("dark", s * 11, 0, 55, 0.8, 8, { solid = false }); k:lamp(s * 11, 8, 55)
	end
	k:gate("stone", 0, 59, 18, 20)
	-- Behind the walls: the temple's roofs and the cliffs of the bay.
	for i, p in { { -96, -70, 40 }, { 96, -82, 46 }, { 0, -112, 60 } } do
		local w = 34 + i * 3
		k:block("marble", p[1], p[3], p[2], w, p[3], w, { solid = false }); k:block("tile", p[1], p[3] + 3, p[2], w + 12, 3, w + 12, { solid = false }); k:block("tile", p[1], p[3] + 6.6, p[2], w, 3.6, w, { solid = false })
		k:block("marble", p[1], p[3] + 16, p[2], w * 0.6, 10, w * 0.6, { solid = false }); k:block("tile", p[1], p[3] + 19, p[2], w * 0.95, 3, w * 0.95, { solid = false }); k:pillar("gold", p[1], p[3] + 19, p[2], 1.4, 8, { solid = false })
	end
	k:peak("rock", -150, 0, -60, 110, 86); k:peak("rock", 156, 0, -30, 120, 74); k:peak("rock", -140, 0, 90, 90, 60)
end
