--!strict
-- The plaza where the four roads meet, outside the lobby's gate: both duels with Ash.
local HUES = { Color3.fromRGB(208, 72, 40), Color3.fromRGB(44, 120, 186), Color3.fromRGB(112, 146, 62), Color3.fromRGB(214, 226, 240) }
return function(k: any, _chapter: any)
	k:court("stone", 110)
	-- A low ring wall, open where the four roads leave.
	k:around(24, 63, function(x, z, turn, i)
		if i % 6 == 0 then return end
		k:block("stone", x, 4, z, 15, 4, 2.4, { turn = turn })
		k:block("slate", x, 4.6, z, 15.6, 0.6, 3.2, { turn = turn })
	end)
	-- A gate in each element's colour at the end of each road.
	for i, a in { 0, 90, 180, 270 } do
		local r = math.rad(a)
		local x, z = math.sin(r) * 70, math.cos(r) * 70
		k:gate("dark", x, z, 18, 16, a)
		k:block("cloth", x, 14, z, if a % 180 == 0 then 6 else 0.3, 9, if a % 180 == 0 then 0.3 else 6, { color = HUES[i], solid = false })
		for _, s in { -1, 1 } do k:lamp(x + math.cos(r) * 14 * s, 6, z - math.sin(r) * 14 * s) end
	end
	-- Houses between the roads.
	for q = 0, 3 do
		for n = -1, 1 do
			local a = math.rad(45 + q * 90 + n * 19)
			local far = 88 + (n * n) * 4
			local x, z, turn = math.sin(a) * far, math.cos(a) * far, math.deg(a)
			local h = 13 + ((q * 3 + n) % 3) * 4
			k:block(if n == 0 then "stone" else "marble", x, h, z, 22, h, 16, { turn = turn })
			k:block("dark", x, h * 0.55, z, 22.6, 1, 16.6, { turn = turn })
			k:block("roof", x, h + 2, z, 28, 2, 21, { turn = turn, color = if (q + n) % 2 == 0 then Color3.fromRGB(62, 128, 142) else nil })
			k:block("roof", x, h + 4.4, z, 20, 2.4, 13, { turn = turn, color = if (q + n) % 2 == 0 then Color3.fromRGB(62, 128, 142) else nil })
			-- Lit windows toward the plaza.
			for w = -1, 1 do
				local wx = x - math.sin(a) * 8.2 + math.cos(a) * w * 6
				local wz = z - math.cos(a) * 8.2 - math.sin(a) * w * 6
				k:block("glow", wx, h - 3, wz, 3, 3.4, 0.4, { turn = turn, solid = false })
			end
		end
	end
	-- The plaza bell, silent, in its frame over the north road.
	for _, x in { -1, 1 } do k:block("dark", x * 8, 30, -84, 2.4, 30, 2.4) end
	k:block("dark", 0, 31, -84, 24, 2.4, 3)
	k:block("roof", 0, 34, -84, 28, 2, 9)
	k:pillar("gold", 0, 18, -84, 8, 8); k:ball("gold", 0, 22, -84, 8, { solid = false })
	-- Market stalls and trees by the wall.
	for i, a in { 22, 68, 112, 158, 202, 248, 292, 338 } do
		local r = math.rad(a)
		local x, z = math.sin(r) * 70, math.cos(r) * 70
		if i % 2 == 0 then
			k:pillar("dark", x, 0, z, 1.6, 8); k:ball("grass", x, 6, z, 11, { solid = false }); k:ball("grass", x + 3, 10, z - 2, 8, { solid = false })
		else
			for _, s in { -1, 1 } do k:block("dark", x + math.cos(r) * 4 * s, 8, z - math.sin(r) * 4 * s, 0.6, 8, 0.6) end
			k:block("wood", x, 3.4, z, 8, 3.4, 3, { turn = a })
			k:block("cloth", x, 9, z, 10, 0.4, 7, { turn = a, tilt = 12, color = HUES[i // 2 + 1], solid = false })
		end
	end
end
