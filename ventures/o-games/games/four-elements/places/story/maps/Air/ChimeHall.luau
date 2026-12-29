--!strict
-- 6 The Chime Hall: three rooms in a row under a high roof, open to the evening sky at the sides.
local S = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.AirScenery)(Color3)
return function(k: any, chapter: any)
	k:court("marble", 72, 57)
	local HALF = chapter.half
	-- The two long walls are solids; here are their pillars, the gold band and the windows.
	for i = -5, 5 do
		local z = i * 11
		for _, s in { -1, 1 } do
			k:pillar("tile", s * (HALF - 0.8), 0, z, 2.4, 24, { solid = false })
			k:block("gold", s * (HALF - 0.8), 24.8, z, 3.4, 1, 3.4, { solid = false }); k:block("gold", s * (HALF - 0.8), 0.9, z, 3.2, 0.9, 3.2, { solid = false })
			if i < 5 then k:block("glass", s * (HALF - 0.1), 17, z + 5.5, 0.3, 11, 5.6, { solid = false, color = if i % 2 == 0 then Color3.fromRGB(150, 208, 240) else Color3.fromRGB(246, 206, 128), clear = 0.1 }) end
		end
		-- Beams with the open sky between them.
		k:block("dark", 0, 29, z, HALF * 2 + 8, 1.8, 1.8, { solid = false })
	end
	for _, s in { -1, 1 } do k:block("tile", s * 23, 34, 0, 22, 1.4, 124, { solid = false, roll = s * -24 }); k:block("dark", s * 12.5, 30.4, 0, 1.4, 1.4, 122, { solid = false }) end
	k:block("marble", 0, 26, -61, HALF * 2 + 8, 26, 3); k:block("marble", 0, 26, 61, HALF * 2 + 8, 26, 3)
	for n, r in chapter.rooms do
		-- A long rack for each row of chimes: longer tubes on the low side.
		local z, wide = r.z - 8, r.chimes * 8.5
		for _, s in { -1, 1 } do k:block("dark", s * (wide / 2 + 1), 15, z - 1.4, 1.2, 15, 1.2, { solid = false }) end
		k:block("dark", 0, 15.8, z - 1.4, wide + 6, 1.2, 1.6, { solid = false }); k:block("gold", 0, 16.4, z - 1.4, wide + 8, 0.5, 2.4, { solid = false })
		for c = 1, r.chimes do
			local x, long = (c - (r.chimes + 1) / 2) * 8.5, 10.5 - c * (6 / r.chimes)
			k:block("dark", x, 14.6, z - 1.4, 0.2, 14.6 - long - 2, 0.2, { solid = false })
			k:pillar("gold", x, 0.02, z, 5.4, 0.16, { solid = false, shade = false })
			for q = -1, 1 do k:pillar(if q == 0 then "crystal" else "iron", x + q * 1.1, 13 - long, z - 1.4, 0.7, long - math.abs(q), { solid = false }) end
		end
		-- The floor of each room is a scroll of rings, like sound going out.
		for i = 1, 3 do k:pillar(if i % 2 == 1 then "tile" else "marble", 0, i * 0.05, r.z + 5, 24 - i * 6, 0.14, { solid = false, shade = false }) end
		for _, s in { -1, 1 } do
			k:lamp(s * 24, 9, r.z + 14); k:block("cloth", s * 26, 23, r.z - 1, 0.3, 9, 5, { solid = false, color = S.SAIL[n + (s + 1) // 2] })
		end
	end
	for _, z in { 19, -19 } do
		k:gate("gold", 0, z, 14, 17, 0); k:ball("crystal", 0, 19.5, z + 1.8, 2.4, { solid = false })
	end
	-- Outside: terraces, trees, the far islands.
	for i = 0, 9 do for _, s in { -1, 1 } do if i % 2 == 0 then S.tree(k, s * 46, 0, -54 + i * 12, 12 + i % 3 * 2, i % 4 == 0) end end end
	for i, t in { { -150, 10, -70, 90, "mill" }, { 150, 26, 30, 84, "hall" }, { -140, 4, 90, 70, "tree" }, { 130, 40, -150, 76, "tree" } } do S.isle(k, t[1], t[2], t[3], t[4], t[5]) end
	S.under(k, 0, -5, 0, 144, 144, 1, 70); S.clouds(k, -220, -220, 220, 220, -44, 110)
end
